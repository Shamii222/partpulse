import 'dart:async';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:partpulse/core/config/env.dart';
import 'package:partpulse/models/enums.dart';
import 'backend.dart';
import 'models.dart';

/// Live backend. All business rules run inside Postgres functions
/// (supabase/migrations/*_functions.sql); this class only calls them.
class SupabaseBackend extends Backend {
  @override
  bool get isDemo => false;

  AppRules _rules = const AppRules();
  @override
  AppRules get rules => _rules;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  Future<void> init() async {
    await Supabase.initialize(url: Env.supabaseUrl, anonKey: Env.supabaseAnonKey);
    if (isSignedIn) await _loadRules();
  }

  Future<void> _loadRules() async {
    try {
      final m = await _db.from('app_settings').select().single();
      _rules = AppRules(
        signupBonus: m['signup_bonus_tokens'] as int,
        vendorBidCost: m['vendor_bid_cost'] as int,
        customerAcceptCost: m['customer_accept_cost'] as int,
      );
    } catch (_) {/* keep defaults */}
  }

  /// Runs an RPC and converts Postgres errors into [BackendException].
  Future<dynamic> _rpc(String fn, [Map<String, dynamic>? params]) async {
    try {
      return await _db.rpc(fn, params: params);
    } on PostgrestException catch (e) {
      throw BackendException.fromMessage(e.message);
    } on AuthException catch (e) {
      throw BackendException('NOT_AUTHENTICATED', e.message);
    }
  }

  List<Map<String, dynamic>> _rows(dynamic res) =>
      (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  DateTime _dt(dynamic v) => DateTime.parse(v as String).toLocal();
  double _num(dynamic v) => (v as num).toDouble();

  // ------------------------------------------------------------------ auth
  @override
  bool get isSignedIn => _db.auth.currentSession != null;
  @override
  String? get currentUserId => _db.auth.currentUser?.id;

  @override
  Future<void> signInWithGoogle() async {
    // Real Google identity: the ID token is verified by Supabase Auth.
    final google = GoogleSignIn(serverClientId: Env.googleWebClientId, scopes: const ['email', 'profile']);
    final account = await google.signIn();
    if (account == null) throw const BackendException('CANCELLED', 'Sign-in cancelled');
    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null) throw const BackendException('NOT_AUTHENTICATED', 'Google did not return an ID token');
    try {
      await _db.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: auth.accessToken,
      );
    } on AuthException catch (e) {
      throw BackendException('NOT_AUTHENTICATED', e.message);
    }
    await _loadRules();
  }

  @override
  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _db.auth.signOut();
  }

  // --------------------------------------------------------------- profile
  @override
  Future<UserProfile?> fetchProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final m = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    return m == null ? null : UserProfile.fromMap(m);
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String phone,
    required String city,
    required String address,
    required String countryCode,
  }) async {
    final res = await _rpc('update_my_profile', {
      'p_full_name': fullName,
      'p_phone': phone,
      'p_city': city,
      'p_address': address,
      'p_country': countryCode,
    });
    return UserProfile.fromMap(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<Set<UserRole>> fetchRoles() async {
    final uid = currentUserId;
    if (uid == null) return {};
    final rows = await _db.from('user_roles').select('role').eq('user_id', uid);
    return rows
        .map((r) => r['role'] as String)
        .where((r) => r == 'customer' || r == 'vendor')
        .map((r) => r == 'vendor' ? UserRole.vendor : UserRole.customer)
        .toSet();
  }

  @override
  Future<void> activateRole(UserRole role) async => _rpc('activate_role', {'p_role': role.name});

  // ----------------------------------------------------------------- store
  @override
  Future<VendorStore?> fetchVendorStore() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final m = await _db
        .from('vendor_profiles')
        .select('*, markets(name), vendor_categories(part_categories(name)), vendor_brands(vehicle_makes(name))')
        .eq('user_id', uid)
        .maybeSingle();
    if (m == null) return null;
    return _storeFromMap(m);
  }

  VendorStore _storeFromMap(Map<String, dynamic> m) {
    final cats = ((m['vendor_categories'] as List?) ?? [])
        .map((e) => (e as Map)['part_categories']?['name'] as String?)
        .whereType<String>()
        .toSet();
    final brands = ((m['vendor_brands'] as List?) ?? [])
        .map((e) => (e as Map)['vehicle_makes']?['name'] as String?)
        .whereType<String>()
        .toSet();
    final conds = ((m['conditions'] as List?) ?? []).map((c) => PartConditionX.fromDb(c as String)).toSet();
    return VendorStore(
      details: VendorStoreInput(
        businessName: m['business_name'] as String,
        businessType: m['business_type'] as String,
        establishedYear: m['established_year'] as int?,
        whatsapp: (m['whatsapp'] ?? '') as String,
        market: (m['markets']?['name'] ?? '') as String,
        city: (m['city'] ?? '') as String,
        shopAddress: (m['shop_address'] ?? '') as String,
        deliveryRadius: DeliveryRadiusX.fromDb(m['delivery_radius'] as String?),
        deliveryTime: (m['delivery_time'] ?? '') as String,
        inventorySize: (m['inventory_size'] ?? '') as String,
        conditions: conds,
        categories: cats,
        brands: brands,
      ),
      status: VendorStatusX.fromDb(m['verification_status'] as String?),
      isLive: m['is_live'] as bool? ?? false,
      rating: _num(m['rating_avg'] ?? 0),
      ratingCount: m['rating_count'] as int? ?? 0,
    );
  }

  @override
  Future<VendorStore> saveVendorStore(VendorStoreInput i) async {
    await _rpc('save_vendor_profile', {
      'p_business_name': i.businessName,
      'p_business_type': i.businessType,
      'p_established_year': i.establishedYear,
      'p_whatsapp': i.whatsapp,
      'p_market': i.market,
      'p_city': i.city,
      'p_shop_address': i.shopAddress,
      'p_delivery_radius': i.deliveryRadius.db,
      'p_delivery_time': i.deliveryTime,
      'p_inventory_size': i.inventorySize,
      'p_conditions': i.conditions.map((c) => c.db).toList(),
      'p_categories': i.categories.toList(),
      'p_brands': i.brands.toList(),
    });
    return (await fetchVendorStore())!;
  }

  @override
  Future<List<VendorDocument>> fetchVendorDocuments() async {
    final uid = currentUserId;
    if (uid == null) return [];
    final rows = await _db.from('vendor_documents').select().eq('vendor_id', uid).order('uploaded_at');
    return rows
        .map((m) => VendorDocument(
              id: m['id'] as String,
              type: DocumentTypeX.fromDb(m['doc_type'] as String?),
              fileName: (m['file_name'] ?? '') as String,
              status: m['status'] as String,
              rejectionReason: m['rejection_reason'] as String?,
              uploadedAt: _dt(m['uploaded_at']),
            ))
        .toList();
  }

  @override
  Future<VendorDocument> uploadVendorDocument({
    required DocumentType type,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final uid = currentUserId ?? (throw const BackendException('NOT_AUTHENTICATED'));
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_$safe';
    final lower = safe.toLowerCase();
    final mime = lower.endsWith('.pdf')
        ? 'application/pdf'
        : lower.endsWith('.png')
            ? 'image/png'
            : lower.endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg';
    try {
      await _db.storage.from('vendor-docs').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
    } on StorageException catch (e) {
      throw BackendException('UPLOAD_FAILED', e.message);
    }
    final m = Map<String, dynamic>.from(await _rpc('submit_vendor_document', {
      'p_doc_type': type.db,
      'p_storage_path': path,
      'p_file_name': fileName,
    }) as Map);
    return VendorDocument(
      id: m['id'] as String,
      type: type,
      fileName: fileName,
      status: m['status'] as String,
      uploadedAt: _dt(m['uploaded_at']),
    );
  }

  // -------------------------------------------------------------- customer
  @override
  Future<void> createRequest(NewRequestInput i) async => _rpc('create_request', {
        'p_make': i.make,
        'p_model': i.model,
        'p_year': i.year,
        'p_trim': i.trim,
        'p_engine': i.engine,
        'p_category': i.category,
        'p_part_name': i.partName,
        'p_description': i.description,
        'p_condition': i.condition.db,
        'p_urgency': i.urgency.db,
        'p_broadcast_city': i.broadcastCity,
      });

  @override
  Future<List<RequestSummary>> myRequests() async => _rows(await _rpc('my_requests'))
      .map((m) => RequestSummary(
            id: m['id'] as String,
            partName: m['part_name'] as String,
            category: m['category'] as String,
            vehicle: m['vehicle'] as String,
            condition: PartConditionX.fromDb(m['requested_condition'] as String?),
            urgency: UrgencyX.fromDb(m['urgency'] as String?),
            area: (m['broadcast_city'] ?? 'Nationwide') as String,
            status: requestStatusFromDb(m['status'] as String?),
            createdAt: _dt(m['created_at']),
            expiresAt: _dt(m['expires_at']),
            activeBids: m['active_bids'] as int,
            matchId: m['match_id'] as String?,
          ))
      .toList();

  @override
  Future<List<BidView>> requestBids(String requestId) async =>
      _rows(await _rpc('get_request_bids', {'p_request': requestId}))
          .map((m) => BidView(
                id: m['bid_id'] as String,
                vendorLabel: m['vendor_label'] as String,
                price: _num(m['price']),
                currency: m['currency'] as String,
                condition: PartConditionX.fromDb(m['condition'] as String?),
                availability: m['availability'] as String,
                deliveryTime: m['delivery_time'] as String?,
                warrantyMonths: m['warranty_months'] as int,
                returnPolicy: m['return_policy'] as String?,
                note: m['note'] as String?,
                vendorRating: _num(m['vendor_rating'] ?? 0),
                vendorReviews: m['vendor_reviews'] as int? ?? 0,
                vendorVerified: m['vendor_verified'] as bool? ?? false,
                status: bidStatusFromDb(m['status'] as String?),
                createdAt: _dt(m['created_at']),
                expiresAt: _dt(m['expires_at']),
              ))
          .toList();

  @override
  Future<String> acceptBid(String bidId) async {
    final m = Map<String, dynamic>.from(await _rpc('accept_bid', {'p_bid': bidId}) as Map);
    return m['id'] as String;
  }

  @override
  Future<void> cancelRequest(String requestId) async => _rpc('cancel_request', {'p_request': requestId});

  // ---------------------------------------------------------------- vendor
  @override
  Future<List<FeedItem>> vendorFeed() async => _rows(await _rpc('vendor_feed'))
      .map((m) => FeedItem(
            requestId: m['request_id'] as String,
            partName: m['part_name'] as String,
            category: m['category'] as String,
            vehicle: m['vehicle'] as String,
            condition: PartConditionX.fromDb(m['requested_condition'] as String?),
            urgency: UrgencyX.fromDb(m['urgency'] as String?),
            area: m['area'] as String,
            createdAt: _dt(m['created_at']),
            expiresAt: _dt(m['expires_at']),
            bidCount: m['bid_count'] as int,
            myBidId: m['my_bid_id'] as String?,
            mismatch: m['match_note'] as String?,
          ))
      .toList();

  @override
  Future<void> placeBid(PlaceBidInput i) async => _rpc('place_bid', {
        'p_request': i.requestId,
        'p_price': i.price,
        'p_condition': i.condition.db,
        'p_availability': i.availability,
        'p_delivery_time': i.deliveryTime,
        'p_warranty_months': i.warrantyMonths,
        'p_return_policy': i.returnPolicy,
        'p_note': i.note,
      });

  @override
  Future<List<MyBid>> myBids() async => _rows(await _rpc('my_bids'))
      .map((m) => MyBid(
            id: m['bid_id'] as String,
            requestId: m['request_id'] as String,
            partName: m['part_name'] as String,
            vehicle: m['vehicle'] as String,
            price: _num(m['price']),
            currency: (m['currency'] ?? 'PKR') as String,
            status: bidStatusFromDb(m['status'] as String?),
            createdAt: _dt(m['created_at']),
            expiresAt: _dt(m['expires_at']),
            matchId: m['match_id'] as String?,
          ))
      .toList();

  @override
  Future<MatchContact> matchContact(String matchId) async {
    final rows = _rows(await _rpc('get_match_contact', {'p_match': matchId}));
    if (rows.isEmpty) throw const BackendException('NOT_ALLOWED');
    final m = rows.first;
    return MatchContact(
      otherRole: m['role'] == 'vendor' ? UserRole.vendor : UserRole.customer,
      displayName: (m['display_name'] ?? '') as String,
      phone: m['phone'] as String?,
      whatsapp: m['whatsapp'] as String?,
      city: m['city'] as String?,
      address: m['address'] as String?,
      verified: m['verified'] as bool? ?? false,
      partName: m['part_name'] as String,
      agreedPrice: _num(m['agreed_price']),
      currency: (m['currency'] ?? 'PKR') as String,
    );
  }

  // ---------------------------------------------------------------- wallet
  @override
  Future<WalletInfo> wallet(UserRole role) async {
    final rows = _rows(await _rpc('my_wallet', {'p_role': role.name}));
    if (rows.isEmpty) return const WalletInfo(balance: 0);
    final m = rows.first;
    return WalletInfo(
      balance: m['balance'] as int,
      expiringSoon: m['expiring_soon'] as int? ?? 0,
      nextExpiry: m['next_expiry'] == null ? null : _dt(m['next_expiry']),
    );
  }

  @override
  Future<List<WalletTxn>> walletTransactions(UserRole role) async {
    final uid = currentUserId;
    if (uid == null) return [];
    final w = await _db.from('wallets').select('id').eq('user_id', uid).eq('role', role.name).maybeSingle();
    if (w == null) return [];
    final rows = await _db
        .from('wallet_transactions')
        .select()
        .eq('wallet_id', w['id'] as String)
        .order('created_at', ascending: false)
        .limit(100);
    return rows
        .map((m) => WalletTxn(
              type: m['type'] as String,
              amount: m['amount'] as int,
              balanceAfter: m['balance_after'] as int,
              note: m['note'] as String?,
              createdAt: _dt(m['created_at']),
            ))
        .toList();
  }

  @override
  Future<List<TokenPack>> tokenPacks() async {
    final rows = await _db.from('token_packages').select().eq('active', true).order('sort_order');
    final packs = rows
        .map((m) => TokenPack(
              productId: m['product_id'] as String,
              tokens: m['tokens'] as int,
              label: m['label'] as String,
            ))
        .toList();
    // Attach real, localized prices from Google Play.
    final iap = InAppPurchase.instance;
    if (packs.isEmpty || !await iap.isAvailable()) return packs;
    final res = await iap.queryProductDetails(packs.map((p) => p.productId).toSet());
    final prices = {for (final d in res.productDetails) d.id: d.price};
    return packs.map((p) => prices[p.productId] == null ? p : p.withPrice(prices[p.productId]!)).toList();
  }

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  final Map<String, Completer<int>> _pending = {};

  void _listenPurchases() {
    _purchaseSub ??= InAppPurchase.instance.purchaseStream.listen(_onPurchases, onError: (Object e) {
      for (final c in _pending.values) {
        if (!c.isCompleted) c.completeError(BackendException('PURCHASE_FAILED', e.toString()));
      }
      _pending.clear();
    });
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final waiter = _pending[p.productID];
      switch (p.status) {
        case PurchaseStatus.pending:
          break; // wait for the next update
        case PurchaseStatus.canceled:
          _pending.remove(p.productID)?.completeError(const BackendException('PURCHASE_CANCELLED'));
          break;
        case PurchaseStatus.error:
          _pending.remove(p.productID)
              ?.completeError(BackendException('PURCHASE_FAILED', p.error?.message ?? 'Purchase failed'));
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          try {
            final res = await _db.functions.invoke('verify-play-purchase', body: {
              'productId': p.productID,
              'purchaseToken': p.verificationData.serverVerificationData,
              'role': _pendingRole[p.productID] ?? 'customer',
            });
            final balance = (res.data as Map)['balance'] as int;
            if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
            _pending.remove(p.productID);
            if (waiter != null && !waiter.isCompleted) waiter.complete(balance);
          } catch (e) {
            // Not completed -> Google re-delivers it next launch, so tokens are never lost.
            _pending.remove(p.productID)?.completeError(BackendException('PURCHASE_FAILED', e.toString()));
          }
          break;
      }
    }
  }

  final Map<String, String> _pendingRole = {};

  @override
  Future<int> buyTokens(UserRole role, TokenPack pack) async {
    final iap = InAppPurchase.instance;
    if (!await iap.isAvailable()) throw const BackendException('BILLING_UNAVAILABLE');
    _listenPurchases();
    final res = await iap.queryProductDetails({pack.productId});
    if (res.productDetails.isEmpty) {
      throw BackendException('INVALID_INPUT', 'Product ${pack.productId} is not set up in Google Play Console');
    }
    final c = Completer<int>();
    _pending[pack.productId] = c;
    _pendingRole[pack.productId] = role.name;
    await iap.buyConsumable(
      purchaseParam: PurchaseParam(
        productDetails: res.productDetails.first,
        // Server checks this so a receipt can only credit this account + role.
        applicationUserName: '${currentUserId!}:${role.name}',
      ),
    );
    return c.future.timeout(const Duration(minutes: 5));
  }

  // --------------------------------------------------------- notifications
  @override
  Future<List<AppNotification>> notifications() async {
    final uid = currentUserId;
    if (uid == null) return [];
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    return rows
        .map((m) => AppNotification(
              id: m['id'] as String,
              type: m['type'] as String,
              title: m['title'] as String,
              body: m['body'] as String,
              isRead: m['is_read'] as bool,
              createdAt: _dt(m['created_at']),
              data: {
                ...Map<String, dynamic>.from((m['data'] ?? {}) as Map),
                'role': m['role'],
              },
            ))
        .toList();
  }

  @override
  Future<void> markNotificationsRead() async => _rpc('mark_notifications_read');
}
