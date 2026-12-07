import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'package:partpulse/data/backend.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/countries.dart';
import 'package:partpulse/models/enums.dart';

/// Single source of truth for the UI. Screens read fields and call methods;
/// every method talks to the [Backend] and then refreshes the cached data.
/// Methods throw [BackendException]; show `e.friendly` to the user.
class AppState extends ChangeNotifier {
  final Backend backend;
  AppState(this.backend);

  UserProfile? profile;
  Set<UserRole> roles = {};
  UserRole? currentRole;

  VendorStore? vendorStore;
  List<VendorDocument> vendorDocs = [];

  List<RequestSummary> myRequests = [];
  List<FeedItem> feed = [];
  List<MyBid> myBids = [];
  final Map<UserRole, WalletInfo> wallets = {};
  final Map<UserRole, List<WalletTxn>> walletTxns = {};
  List<AppNotification> notifications = [];
  List<TokenPack> tokenPacks = [];

  bool loading = false;
  Timer? _poll;

  bool get isDemo => backend.isDemo;
  AppRules get rules => backend.rules;
  bool get isSignedIn => backend.isSignedIn;

  /// The user's country: decides currency of their bids, phone format and city list.
  Country get country => countryOf(profile?.countryCode);

  int tokens(UserRole r) => wallets[r]?.balance ?? 0;
  int get customerTokens => tokens(UserRole.customer);
  int get vendorTokens => tokens(UserRole.vendor);

  int unreadFor(UserRole r) =>
      notifications.where((n) => !n.isRead && (n.data['role'] == null || n.data['role'] == r.name)).length;

  List<AppNotification> notificationsFor(UserRole r) =>
      notifications.where((n) => n.data['role'] == null || n.data['role'] == r.name).toList();

  // ------------------------------------------------------------ session
  /// Returns a notice to show the user, if any (demo: Google not set up yet).
  Future<String?> signInWithGoogle() async {
    await backend.signInWithGoogle();
    await loadSession();
    return backend.takeSignInNotice();
  }

  /// Loads profile, roles and store after sign-in or app restart.
  Future<void> loadSession() async {
    profile = await backend.fetchProfile();
    roles = await backend.fetchRoles();
    if (roles.contains(UserRole.vendor)) {
      vendorStore = await backend.fetchVendorStore();
      vendorDocs = await backend.fetchVendorDocuments();
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    _poll?.cancel();
    await backend.signOut();
    profile = null;
    roles = {};
    currentRole = null;
    vendorStore = null;
    vendorDocs = [];
    myRequests = [];
    feed = [];
    myBids = [];
    wallets.clear();
    walletTxns.clear();
    notifications = [];
    notifyListeners();
  }

  Future<void> saveProfile({
    required String fullName,
    required String phone,
    required String city,
    required String address,
    required String countryCode,
  }) async {
    profile = await backend.updateProfile(
        fullName: fullName, phone: phone, city: city, address: address, countryCode: countryCode);
    notifyListeners();
  }

  /// Activates the role (first time: creates the wallet with the welcome
  /// tokens) and makes it the current role.
  Future<void> enterRole(UserRole role) async {
    await backend.activateRole(role);
    roles.add(role);
    currentRole = role;
    if (role == UserRole.vendor) {
      vendorStore = await backend.fetchVendorStore();
      vendorDocs = await backend.fetchVendorDocuments();
    }
    await refreshAll();
    _startPolling();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(Duration(seconds: isDemo ? 5 : 20), (_) => refreshAll(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> refreshAll({bool silent = false}) async {
    final role = currentRole;
    if (role == null || !isSignedIn) return;
    try {
      final w = await backend.wallet(role);
      wallets[role] = w;
      notifications = await backend.notifications();
      if (role == UserRole.customer) {
        myRequests = await backend.myRequests();
      } else {
        vendorStore = await backend.fetchVendorStore();
        vendorDocs = await backend.fetchVendorDocuments();
        feed = await backend.vendorFeed();
        myBids = await backend.myBids();
      }
    } on BackendException {
      if (!silent) rethrow;
    } catch (e) {
      if (!silent) rethrow;
      debugPrint('refresh failed: $e');
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ customer
  Future<void> createRequest(NewRequestInput input) async {
    await backend.createRequest(input);
    await refreshAll();
  }

  Future<List<BidView>> bidsFor(String requestId) => backend.requestBids(requestId);

  Future<String> acceptBid(String bidId) async {
    final matchId = await backend.acceptBid(bidId);
    await refreshAll();
    return matchId;
  }

  Future<void> cancelRequest(String requestId) async {
    await backend.cancelRequest(requestId);
    await refreshAll();
  }

  // -------------------------------------------------------------- vendor
  Future<void> saveVendorStore(VendorStoreInput input) async {
    vendorStore = await backend.saveVendorStore(input);
    notifyListeners();
  }

  Future<void> uploadVendorDocument(DocumentType type, String fileName, Uint8List bytes) async {
    await backend.uploadVendorDocument(type: type, fileName: fileName, bytes: bytes);
    vendorDocs = await backend.fetchVendorDocuments();
    vendorStore = await backend.fetchVendorStore();
    notifyListeners();
  }

  Future<void> placeBid(PlaceBidInput input) async {
    await backend.placeBid(input);
    await refreshAll();
  }

  Future<void> demoApproveStore() async {
    await backend.demoApproveStore();
    vendorStore = await backend.fetchVendorStore();
    vendorDocs = await backend.fetchVendorDocuments();
    await refreshAll(silent: true);
  }

  // -------------------------------------------------------------- shared
  Future<MatchContact> matchContact(String matchId) => backend.matchContact(matchId);

  Future<void> loadWallet(UserRole role) async {
    wallets[role] = await backend.wallet(role);
    walletTxns[role] = await backend.walletTransactions(role);
    notifyListeners();
  }

  Future<void> loadTokenPacks() async {
    tokenPacks = await backend.tokenPacks();
    notifyListeners();
  }

  Future<void> buyTokens(UserRole role, TokenPack pack) async {
    await backend.buyTokens(role, pack);
    await loadWallet(role);
    notifications = await backend.notifications();
    notifyListeners();
  }

  Future<void> markNotificationsRead() async {
    await backend.markNotificationsRead();
    notifications = await backend.notifications();
    notifyListeners();
  }
}
