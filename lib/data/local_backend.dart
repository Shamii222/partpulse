import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:partpulse/models/countries.dart';
import 'package:partpulse/models/enums.dart';
import 'backend.dart';
import 'models.dart';
import 'package:partpulse/core/config/env.dart';

/// In-memory backend for demo/testing. Follows the SAME rules as the SQL
/// functions (50 welcome tokens, 25 per bid, 3-day bid/request window,
/// 60-day token expiry, anonymous bids, contact only after accept,
/// locked vendor fields). Data resets when the app restarts.
class LocalBackend extends Backend {
  @override
  bool get isDemo => true;

  @override
  final AppRules rules = const AppRules();

  final _rnd = Random();
  String _id() => '${DateTime.now().microsecondsSinceEpoch}${_rnd.nextInt(9999)}';

  bool _signedIn = false;
  UserProfile? _profile;
  final Set<UserRole> _roles = {};
  final Map<UserRole, _Wallet> _wallets = {};
  _Store? _store;
  final List<VendorDocument> _docs = [];
  final List<_Req> _myRequests = [];
  final List<_Req> _otherRequests = [];
  final List<_Bid> _myBids = [];
  final Map<String, MatchContact> _matches = {};
  final List<AppNotification> _notes = [];

  @override
  Future<void> init() async => _seed();

  // ------------------------------------------------------------------ auth
  @override
  bool get isSignedIn => _signedIn;
  @override
  String? get currentUserId => _signedIn ? 'demo-user' : null;

  String? _signInNotice;

  @override
  String? takeSignInNotice() {
    final n = _signInNotice;
    _signInNotice = null;
    return n;
  }

  /// Demo sign-in still opens the real Google account picker, so testers see
  /// the same screen as the live app. Name and email come from the chosen
  /// account. If Google sign-in is not configured for this build yet (no
  /// OAuth client for the app's package + SHA-1), it falls back to a demo
  /// account so testing can continue.
  @override
  Future<void> signInWithGoogle() async {
    GoogleSignInAccount? account;
    try {
      final google = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: Env.googleWebClientId.isEmpty ? null : Env.googleWebClientId,
      );
      account = await google.signIn();
      if (account == null) throw const BackendException('CANCELLED', 'Sign-in cancelled');
    } on BackendException {
      rethrow;
    } catch (e) {
      debugPrint('Google sign-in unavailable in demo: $e');
      _signInNotice = 'Google sign-in is not connected yet (one-time Google Cloud setup needed). '
          'Signed in with a demo account for testing.';
    }
    _signedIn = true;
    if (account != null) {
      final a = account;
      final p = _profile;
      _profile = p == null || p.email != a.email
          ? UserProfile(id: 'demo-user', email: a.email, fullName: a.displayName, avatarUrl: a.photoUrl)
          : p;
    } else {
      _profile ??= const UserProfile(id: 'demo-user', email: 'demo.user@gmail.com', fullName: 'Demo User');
    }
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
  }

  // --------------------------------------------------------------- profile
  @override
  Future<UserProfile?> fetchProfile() async => _profile;

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String phone,
    required String city,
    required String address,
    required String countryCode,
  }) async {
    final p = _profile!;
    if ((_store?.contactLocked ?? false) && countryCode != p.countryCode) {
      throw const BackendException(
          'FIELD_LOCKED', 'Country, phone and address cannot be changed after store verification. Contact support.');
    }
    final normalized = normalizePhone(phone, countryOf(countryCode));
    if (fullName.trim().isEmpty || city.trim().isEmpty || address.trim().isEmpty) {
      throw const BackendException('INVALID_INPUT', 'Name, phone, city and address are required');
    }
    if ((_store?.contactLocked ?? false) && (normalized != p.phone || address.trim() != p.address)) {
      throw const BackendException(
          'FIELD_LOCKED', 'Phone and address cannot be changed after store verification. Contact support.');
    }
    _profile = p.copyWith(
        fullName: fullName.trim(), phone: normalized, city: city.trim(), address: address.trim(), countryCode: countryCode);
    return _profile!;
  }

  @override
  Future<Set<UserRole>> fetchRoles() async => {..._roles};

  @override
  Future<void> activateRole(UserRole role) async {
    if (!(_profile?.isComplete ?? false)) throw const BackendException('PROFILE_INCOMPLETE');
    _roles.add(role);
    if (!_wallets.containsKey(role)) {
      final w = _Wallet();
      _wallets[role] = w;
      w.credit(rules.signupBonus, 'signup_bonus', 'Welcome bonus', rules.tokenTtl);
    }
  }

  // ----------------------------------------------------------------- store
  @override
  Future<VendorStore?> fetchVendorStore() async => _store?.toPublic();

  @override
  Future<VendorStore> saveVendorStore(VendorStoreInput input) async {
    final wa = normalizePhone(input.whatsapp, _country);
    if (input.businessName.trim().isEmpty || input.shopAddress.trim().isEmpty || input.city.trim().isEmpty) {
      throw const BackendException('INVALID_INPUT', 'Business name, WhatsApp, city and shop address are required');
    }
    if (input.categories.isEmpty) throw const BackendException('INVALID_INPUT', 'Pick at least one part category');
    final old = _store;
    if (old != null && old.contactLocked) {
      final o = old.input;
      if (o.businessName != input.businessName.trim() ||
          o.whatsapp != wa ||
          o.city != input.city.trim() ||
          o.shopAddress != input.shopAddress.trim()) {
        throw const BackendException(
            'FIELD_LOCKED', 'Business name, WhatsApp, city and shop address are locked after verification');
      }
    }
    final cleaned = VendorStoreInput(
      businessName: input.businessName.trim(),
      businessType: input.businessType,
      establishedYear: input.establishedYear,
      whatsapp: wa,
      market: input.market.trim(),
      city: input.city.trim(),
      shopAddress: input.shopAddress.trim(),
      deliveryRadius: input.deliveryRadius,
      deliveryTime: input.deliveryTime,
      inventorySize: input.inventorySize,
      conditions: input.conditions,
      categories: input.categories,
      brands: input.brands,
    );
    _store = _Store(cleaned, old?.status ?? VendorStatus.draft);
    return _store!.toPublic();
  }

  @override
  Future<List<VendorDocument>> fetchVendorDocuments() async => [..._docs];

  @override
  Future<VendorDocument> uploadVendorDocument({
    required DocumentType type,
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (_store == null) throw const BackendException('INVALID_INPUT', 'Save the store profile first');
    await Future.delayed(const Duration(milliseconds: 600));
    final d = VendorDocument(
        id: _id(), type: type, fileName: fileName, status: 'pending', uploadedAt: DateTime.now());
    _docs.add(d);
    if (_store!.status == VendorStatus.draft || _store!.status == VendorStatus.rejected) {
      _store!.status = VendorStatus.pendingReview;
      // Demo: a pretend admin approves the document after ~10 seconds.
      Future.delayed(const Duration(seconds: 10), () {
        if (_store?.status == VendorStatus.pendingReview) demoApproveStore();
      });
    }
    return d;
  }

  @override
  Future<void> demoApproveStore() async {
    if (_store == null || _docs.isEmpty) return;
    _store!.status = VendorStatus.approved;
    for (var i = 0; i < _docs.length; i++) {
      final d = _docs[i];
      _docs[i] = VendorDocument(
          id: d.id, type: d.type, fileName: d.fileName, status: 'approved', uploadedAt: d.uploadedAt);
    }
    _notify(UserRole.vendor, 'doc_approved', 'Store verified',
        'Your business document was approved. Your store is now live.');
  }

  // -------------------------------------------------------------- customer
  @override
  Future<void> createRequest(NewRequestInput input) async {
    _requireRole(UserRole.customer);
    final now = DateTime.now();
    final r = _Req(
      id: _id(),
      input: input,
      createdAt: now,
      expiresAt: now.add(rules.bidTtl),
      country: _country.code,
    );
    _myRequests.insert(0, r);
    // Demo: two anonymous vendors answer after a few seconds.
    Future.delayed(const Duration(seconds: 6), () => _demoIncomingBid(r, 0.92));
    Future.delayed(const Duration(seconds: 12), () => _demoIncomingBid(r, 1.07));
  }

  void _demoIncomingBid(_Req r, double factor) {
    if (r.status != RequestStatus.open || r.expiresAt.isBefore(DateTime.now())) return;
    final base = 4000 + _rnd.nextInt(20000);
    r.bids.add(_Bid(
      id: _id(),
      requestId: r.id,
      price: (base * factor).roundToDouble(),
      condition: r.input.condition == PartCondition.any ? PartCondition.newPart : r.input.condition,
      availability: factor < 1 ? 'In Stock' : 'Ready in Hours',
      deliveryTime: factor < 1 ? 'Same day' : '1-2 days',
      warrantyMonths: factor < 1 ? 3 : 6,
      returnPolicy: factor < 1 ? '7 days' : 'No return',
      vendor: _demoVendors[_rnd.nextInt(_demoVendors.length)],
      currency: _country.currency,
    ));
    _notify(UserRole.customer, 'new_bid', 'New bid received',
        'A verified vendor sent a quote for ${r.input.partName}.');
  }

  @override
  Future<List<RequestSummary>> myRequests() async {
    final now = DateTime.now();
    return _myRequests
        .where((r) => r.status == RequestStatus.matched || (r.status == RequestStatus.open && r.expiresAt.isAfter(now)))
        .map((r) => r.toSummary(now))
        .toList();
  }

  @override
  Future<List<BidView>> requestBids(String requestId) async {
    final r = _myRequests.firstWhere((x) => x.id == requestId,
        orElse: () => throw const BackendException('NOT_ALLOWED'));
    final now = DateTime.now();
    final ordered = [...r.bids]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final out = <BidView>[];
    for (var i = 0; i < ordered.length; i++) {
      final b = ordered[i];
      final visible = b.status == BidStatus.accepted || (b.status == BidStatus.pending && b.expiresAt.isAfter(now));
      if (!visible) continue;
      out.add(BidView(
        id: b.id,
        vendorLabel: i < 26 ? 'Vendor ${String.fromCharCode(65 + i)}' : 'Vendor ${i + 1}',
        price: b.price,
        currency: b.currency,
        condition: b.condition,
        availability: b.availability,
        deliveryTime: b.deliveryTime,
        warrantyMonths: b.warrantyMonths,
        returnPolicy: b.returnPolicy,
        vendorRating: b.vendor.rating,
        vendorReviews: b.vendor.reviews,
        vendorVerified: true,
        status: b.status,
        createdAt: b.createdAt,
        expiresAt: b.expiresAt,
      ));
    }
    out.sort((a, b) {
      if (a.status == BidStatus.accepted) return -1;
      if (b.status == BidStatus.accepted) return 1;
      return a.price.compareTo(b.price);
    });
    return out;
  }

  @override
  Future<String> acceptBid(String bidId) async {
    _requireRole(UserRole.customer);
    final r = _myRequests.firstWhere((x) => x.bids.any((b) => b.id == bidId),
        orElse: () => throw const BackendException('BID_CLOSED'));
    final now = DateTime.now();
    if (r.status != RequestStatus.open || r.expiresAt.isBefore(now)) throw const BackendException('REQUEST_CLOSED');
    final bid = r.bids.firstWhere((b) => b.id == bidId);
    if (bid.status != BidStatus.pending || bid.expiresAt.isBefore(now)) throw const BackendException('BID_CLOSED');

    _wallets[UserRole.customer]!.spend(rules.customerAcceptCost, 'accept_spend', 'Accepted quote for ${r.input.partName}');
    final matchId = _id();
    bid.status = BidStatus.accepted;
    for (final b in r.bids) {
      if (b.id != bidId && b.status == BidStatus.pending) b.status = BidStatus.rejected;
    }
    r.status = RequestStatus.matched;
    r.matchId = matchId;
    if (bid.ownDemo) {
      // The tester bid on their own request from vendor mode: give the vendor
      // side its own match with the customer's contact details.
      final vendorMatchId = '$matchId-v';
      bid.matchId = vendorMatchId;
      final p = _profile!;
      _matches[vendorMatchId] = MatchContact(
        otherRole: UserRole.customer,
        displayName: p.fullName ?? 'Customer',
        phone: p.phone ?? '',
        whatsapp: p.phone ?? '',
        city: p.city ?? '',
        address: p.address ?? '',
        verified: true,
        partName: r.input.partName,
        agreedPrice: bid.price,
        currency: bid.currency,
      );
      _notify(UserRole.vendor, 'bid_accepted', 'Your bid was accepted!',
          'The customer accepted your quote for ${r.input.partName}. You can now contact them.');
    }
    _matches[matchId] = MatchContact(
      otherRole: UserRole.vendor,
      displayName: bid.vendor.name,
      phone: bid.vendor.phone,
      whatsapp: bid.vendor.phone,
      city: bid.vendor.city,
      address: bid.vendor.address,
      verified: true,
      partName: r.input.partName,
      agreedPrice: bid.price,
      currency: bid.currency,
    );
    return matchId;
  }

  @override
  Future<void> cancelRequest(String requestId) async {
    final r = _myRequests.firstWhere((x) => x.id == requestId);
    if (r.status != RequestStatus.open) throw const BackendException('REQUEST_CLOSED');
    r.status = RequestStatus.cancelled;
  }

  // ---------------------------------------------------------------- vendor
  /// Every open request in the vendor's country (all countries for
  /// "International" stores). Requests that don't fit the store are still
  /// listed, with [FeedItem.mismatch] explaining why.
  /// Demo: the tester's own customer requests are included too, so the whole
  /// flow can be tried on one phone. (The live app never shows your own request.)
  @override
  Future<List<FeedItem>> vendorFeed() async {
    _requireRole(UserRole.vendor);
    final s = _store;
    if (s == null) return [];
    final now = DateTime.now();
    final all = [..._myRequests.map((r) => (r, true)), ..._otherRequests.map((r) => (r, false))];
    final items = all
        .where((e) =>
            e.$1.status == RequestStatus.open &&
            e.$1.expiresAt.isAfter(now) &&
            (e.$1.country == _country.code || s.input.deliveryRadius == DeliveryRadius.international))
        .map((e) {
      final r = e.$1;
      final mine = _myBids.where((b) => b.requestId == r.id).toList();
      return FeedItem(
        requestId: r.id,
        partName: r.input.partName,
        category: r.input.category,
        vehicle: '${r.input.year} ${r.input.make} ${r.input.model}',
        condition: r.input.condition,
        urgency: r.input.urgency,
        area: r.country == _country.code
            ? (r.input.broadcastCity ?? 'Nationwide')
            : '${r.input.broadcastCity ?? 'Nationwide'}, ${countryOf(r.country).name}',
        createdAt: r.createdAt,
        expiresAt: r.expiresAt,
        bidCount: r.bids.where((b) => b.status == BidStatus.pending).length,
        myBidId: mine.isEmpty ? null : mine.first.id,
        mismatch: _mismatch(s, r),
        ownDemoRequest: e.$2,
      );
    }).toList()
      ..sort((a, b) {
        final m = (a.mismatch == null ? 0 : 1) - (b.mismatch == null ? 0 : 1);
        if (m != 0) return m;
        final u = (b.urgency == Urgency.urgent ? 1 : 0) - (a.urgency == Urgency.urgent ? 1 : 0);
        return u != 0 ? u : b.createdAt.compareTo(a.createdAt);
      });
    return items;
  }

  /// Same rules as `vendor_feed().match_note` in the database.
  String? _mismatch(_Store s, _Req r) {
    if (!s.input.categories.contains(r.input.category)) {
      return "Your store doesn't sell ${r.input.category} parts";
    }
    if (s.input.brands.isNotEmpty && !s.input.brands.contains(r.input.make)) {
      return "Your store doesn't list ${r.input.make}";
    }
    if (r.input.broadcastCity != null &&
        r.input.broadcastCity != s.input.city &&
        s.input.deliveryRadius == DeliveryRadius.local) {
      return 'Outside your delivery area (${r.input.broadcastCity})';
    }
    return null;
  }

  _Req? _findRequest(String id) {
    for (final r in _myRequests) {
      if (r.id == id) return r;
    }
    for (final r in _otherRequests) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<void> placeBid(PlaceBidInput input) async {
    _requireRole(UserRole.vendor);
    if (!(_store?.isLive ?? false)) {
      throw const BackendException('VENDOR_NOT_LIVE');
    }
    if (input.price <= 0) throw const BackendException('INVALID_INPUT', 'Price must be greater than 0');
    final r = _findRequest(input.requestId) ?? (throw const BackendException('REQUEST_CLOSED'));
    final own = _myRequests.contains(r);
    if (r.status != RequestStatus.open || r.expiresAt.isBefore(DateTime.now())) {
      throw const BackendException('REQUEST_CLOSED');
    }
    if (_myBids.any((b) => b.requestId == r.id)) throw const BackendException('ALREADY_BID');

    _wallets[UserRole.vendor]!.spend(rules.vendorBidCost, 'bid_spend', 'Bid on ${r.input.partName}');
    final bid = _Bid(
      id: _id(),
      requestId: r.id,
      price: input.price,
      condition: input.condition,
      availability: input.availability,
      deliveryTime: input.deliveryTime,
      warrantyMonths: input.warrantyMonths,
      returnPolicy: input.returnPolicy,
      vendor: own ? _selfAsVendor() : _demoVendors.first,
      currency: _country.currency,
      ownDemo: own,
    );
    _myBids.insert(0, bid);
    r.bids.add(bid);

    if (own) {
      // Your own request: you accept it yourself from customer mode.
      _notify(UserRole.customer, 'new_bid', 'New bid received',
          'A verified vendor sent a quote for ${r.input.partName}.');
      return;
    }

    // Demo: the (fake) customer accepts your bid after ~15 s so you can try the
    // post-accept contact / WhatsApp flow on the vendor side.
    Future.delayed(const Duration(seconds: 15), () {
      if (bid.status != BidStatus.pending) return;
      bid.status = BidStatus.accepted;
      r.status = RequestStatus.matched;
      final matchId = _id();
      bid.matchId = matchId;
      _matches[matchId] = MatchContact(
        otherRole: UserRole.customer,
        displayName: r.customerName,
        phone: r.customerPhone,
        whatsapp: r.customerPhone,
        city: r.input.broadcastCity ?? 'Karachi',
        address: r.customerAddress,
        verified: true,
        partName: r.input.partName,
        agreedPrice: bid.price,
        currency: bid.currency,
      );
      _notify(UserRole.vendor, 'bid_accepted', 'Your bid was accepted!',
          'The customer accepted your quote for ${r.input.partName}. You can now contact them.');
    });
  }

  @override
  Future<List<MyBid>> myBids() async {
    final now = DateTime.now();
    final out = <MyBid>[];
    for (final b in _myBids) {
      final r = _findRequest(b.requestId);
      if (r == null) continue;
      final expired = b.status == BidStatus.pending && (b.expiresAt.isBefore(now) || r.expiresAt.isBefore(now));
      if (b.status != BidStatus.accepted && (b.status != BidStatus.pending || expired)) continue;
      out.add(MyBid(
        id: b.id,
        requestId: r.id,
        partName: r.input.partName,
        vehicle: '${r.input.year} ${r.input.make} ${r.input.model}',
        price: b.price,
        currency: b.currency,
        status: b.status,
        createdAt: b.createdAt,
        expiresAt: b.expiresAt,
        matchId: b.matchId,
      ));
    }
    return out;
  }

  @override
  Future<MatchContact> matchContact(String matchId) async =>
      _matches[matchId] ?? (throw const BackendException('NOT_ALLOWED'));

  // ---------------------------------------------------------------- wallet
  @override
  Future<WalletInfo> wallet(UserRole role) async {
    final w = _wallets[role];
    if (w == null) return const WalletInfo(balance: 0);
    final now = DateTime.now();
    final live = w.lots.where((l) => l.remaining > 0 && l.expiresAt.isAfter(now)).toList();
    final soon = live
        .where((l) => l.expiresAt.isBefore(now.add(const Duration(days: 7))))
        .fold<int>(0, (s, l) => s + l.remaining);
    live.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    return WalletInfo(balance: w.balance, expiringSoon: soon, nextExpiry: live.isEmpty ? null : live.first.expiresAt);
  }

  @override
  Future<List<WalletTxn>> walletTransactions(UserRole role) async => [...(_wallets[role]?.txns ?? <WalletTxn>[])]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<TokenPack>> tokenPacks() async => const [
        TokenPack(productId: 'tokens_50', tokens: 50, label: '50 tokens', price: 'Demo'),
        TokenPack(productId: 'tokens_150', tokens: 150, label: '150 tokens', price: 'Demo'),
        TokenPack(productId: 'tokens_500', tokens: 500, label: '500 tokens', price: 'Demo'),
      ];

  @override
  Future<int> buyTokens(UserRole role, TokenPack pack) async {
    final w = _wallets[role] ?? (throw const BackendException('ROLE_REQUIRED'));
    await Future.delayed(const Duration(milliseconds: 700));
    w.credit(pack.tokens, 'purchase', '${pack.label} (demo — no real payment)', rules.tokenTtl);
    _notify(role, 'tokens_credited', 'Tokens added', '${pack.tokens} tokens were added to your wallet.');
    return w.balance;
  }

  // --------------------------------------------------------- notifications
  @override
  Future<List<AppNotification>> notifications() async => [..._notes];

  @override
  Future<void> markNotificationsRead() async {
    for (var i = 0; i < _notes.length; i++) {
      final n = _notes[i];
      _notes[i] = AppNotification(
          id: n.id, type: n.type, title: n.title, body: n.body, isRead: true, createdAt: n.createdAt, data: n.data);
    }
  }

  void _notify(UserRole role, String type, String title, String body) {
    _notes.insert(0, AppNotification(
        id: _id(), type: type, title: title, body: body, isRead: false, createdAt: DateTime.now(),
        data: {'role': role.name}));
  }

  Country get _country => countryOf(_profile?.countryCode);

  void _requireRole(UserRole role) {
    if (!_roles.contains(role)) throw BackendException('ROLE_REQUIRED', role.name);
  }

  // ------------------------------------------------------------------ seed
  static const _demoVendors = [
    _DemoVendor('BrakeHub Auto Parts', '+923001112233', 'Karachi', 'Shop 12, Main auto market, Karachi', 4.6, 38),
    _DemoVendor('Al-Madina Motors', '+923214445566', 'Lahore', 'Plot 7, Auto market, Lahore', 4.3, 21),
    _DemoVendor('Capital Spares', '+923335557788', 'Islamabad', 'Shop 3, I-9 Markaz, Islamabad', 4.8, 54),
  ];

  _DemoVendor _selfAsVendor() {
    final i = _store!.input;
    return _DemoVendor(i.businessName, i.whatsapp, i.city, i.shopAddress, 5.0, 0);
  }

  void _seed() {
    final now = DateTime.now();
    _Req other(String part, String cat, String make, String model, int year, Urgency u, String? city, int minsAgo) =>
        _Req(
          id: _id(),
          input: NewRequestInput(
            make: make, model: model, year: year, category: cat, partName: part,
            condition: PartCondition.any, urgency: u, broadcastCity: city,
          ),
          createdAt: now.subtract(Duration(minutes: minsAgo)),
          expiresAt: now.subtract(Duration(minutes: minsAgo)).add(rules.bidTtl),
          customerName: 'Ahmed Raza',
          customerPhone: '+923451234567',
          customerAddress: 'House 22, Street 4, Gulshan-e-Iqbal, Karachi',
        );
    _otherRequests.addAll([
      other('Front Brake Pads', 'Brake System', 'Toyota', 'Corolla', 2018, Urgency.urgent, 'Karachi', 25),
      other('Alternator', 'Electrical', 'Honda', 'Civic', 2017, Urgency.normal, null, 90),
      other('Radiator', 'Cooling', 'Suzuki', 'Cultus', 2019, Urgency.normal, 'Lahore', 200),
      other('Shock Absorbers (rear)', 'Suspension', 'Toyota', 'Yaris', 2021, Urgency.sourcing, null, 400),
      other('Headlight Assembly', 'Lighting', 'Honda', 'City', 2020, Urgency.urgent, 'Karachi', 15),
    ]);
    // A UAE request: only vendors with "International" delivery radius see it.
    _otherRequests.add(_Req(
      id: _id(),
      input: const NewRequestInput(
        make: 'Toyota', model: 'Land Cruiser', year: 2022, category: 'Brake System', partName: 'Brake discs',
        condition: PartCondition.newPart, urgency: Urgency.normal, broadcastCity: 'Dubai',
      ),
      createdAt: now.subtract(const Duration(minutes: 60)),
      expiresAt: now.subtract(const Duration(minutes: 60)).add(rules.bidTtl),
      customerName: 'Omar Al Mansoori',
      customerPhone: '+971501234567',
      customerAddress: 'Villa 3, Al Barsha, Dubai',
      country: 'AE',
    ));
  }
}

/// Normalises a phone number for [country] to +<dial><number>.
/// Pakistan must be a mobile number (03XX XXXXXXX); same rule as the database.
String normalizePhone(String raw, Country country) {
  var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  final dial = country.dialCode;
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith(dial) && d.length > dial.length + 6) {
    d = d.substring(dial.length);
  } else if (d.startsWith('0')) {
    d = d.substring(1);
  }
  if (country.code == 'PK' && !RegExp(r'^3[0-9]{9}$').hasMatch(d)) {
    throw const BackendException('INVALID_INPUT', 'Enter a valid Pakistani mobile number, e.g. 0300 1234567');
  }
  if (d.length < 6 || d.length > 12) {
    throw BackendException('INVALID_INPUT', 'Enter a valid ${country.name} phone number');
  }
  return '+$dial$d';
}

// ---------------------------------------------------------------- internals
class _DemoVendor {
  final String name, phone, city, address;
  final double rating;
  final int reviews;
  const _DemoVendor(this.name, this.phone, this.city, this.address, this.rating, this.reviews);
}

class _Store {
  final VendorStoreInput input;
  VendorStatus status;
  _Store(this.input, this.status);

  bool get contactLocked =>
      status == VendorStatus.pendingReview || status == VendorStatus.approved || status == VendorStatus.suspended;
  bool get isLive =>
      status == VendorStatus.approved && input.whatsapp.isNotEmpty && input.shopAddress.isNotEmpty;

  VendorStore toPublic() => VendorStore(details: input, status: status, isLive: isLive);
}

class _Req {
  final String id;
  final NewRequestInput input;
  final DateTime createdAt;
  final DateTime expiresAt;
  RequestStatus status = RequestStatus.open;
  String? matchId;
  final List<_Bid> bids = [];
  final String customerName, customerPhone, customerAddress;
  final String country;

  _Req({
    required this.id,
    required this.input,
    required this.createdAt,
    required this.expiresAt,
    this.country = 'PK',
    this.customerName = '',
    this.customerPhone = '',
    this.customerAddress = '',
  });

  RequestSummary toSummary(DateTime now) => RequestSummary(
        id: id,
        partName: input.partName,
        category: input.category,
        vehicle: '${input.year} ${input.make} ${input.model}',
        condition: input.condition,
        urgency: input.urgency,
        area: input.broadcastCity ?? 'Nationwide',
        status: status,
        createdAt: createdAt,
        expiresAt: expiresAt,
        activeBids: bids.where((b) => b.status == BidStatus.pending && b.expiresAt.isAfter(now)).length,
        matchId: matchId,
      );
}

class _Bid {
  final String id;
  final String requestId;
  final double price;
  final PartCondition condition;
  final String availability;
  final String deliveryTime;
  final int warrantyMonths;
  final String returnPolicy;
  final _DemoVendor vendor;
  final String currency;
  final DateTime createdAt = DateTime.now();
  late final DateTime expiresAt = createdAt.add(const Duration(days: 3));
  BidStatus status = BidStatus.pending;
  String? matchId;
  final bool ownDemo;

  _Bid({
    required this.id,
    required this.requestId,
    required this.price,
    required this.condition,
    required this.availability,
    required this.deliveryTime,
    required this.warrantyMonths,
    required this.returnPolicy,
    required this.vendor,
    this.currency = 'PKR',
    this.ownDemo = false,
  });
}

class _Lot {
  final int amount;
  int remaining;
  final DateTime expiresAt;
  _Lot(this.amount, this.expiresAt) : remaining = amount;
}

class _Wallet {
  final List<_Lot> lots = [];
  final List<WalletTxn> txns = [];

  int get balance {
    final now = DateTime.now();
    return lots.where((l) => l.expiresAt.isAfter(now)).fold(0, (s, l) => s + l.remaining);
  }

  void credit(int amount, String type, String note, Duration ttl) {
    lots.add(_Lot(amount, DateTime.now().add(ttl)));
    txns.add(WalletTxn(type: type, amount: amount, balanceAfter: balance, note: note, createdAt: DateTime.now()));
  }

  void spend(int amount, String type, String note) {
    final have = balance;
    if (have < amount) throw BackendException('INSUFFICIENT_TOKENS', 'need $amount, have $have');
    final now = DateTime.now();
    final live = lots.where((l) => l.remaining > 0 && l.expiresAt.isAfter(now)).toList()
      ..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    var left = amount;
    for (final l in live) {
      if (left == 0) break;
      final take = min(l.remaining, left);
      l.remaining -= take;
      left -= take;
    }
    txns.add(WalletTxn(type: type, amount: -amount, balanceAfter: balance, note: note, createdAt: DateTime.now()));
  }
}
