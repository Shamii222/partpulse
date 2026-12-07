import 'dart:typed_data';

import 'package:partpulse/models/enums.dart';
import 'models.dart';

/// One interface, two implementations:
///  * [SupabaseBackend] — the real, live backend (used when SUPABASE_URL is set)
///  * [LocalBackend]    — in-memory demo that follows the same rules, so the app
///                        can be tested before the Supabase project exists.
abstract class Backend {
  bool get isDemo;
  AppRules get rules;

  Future<void> init();

  // ---------- auth ----------
  bool get isSignedIn;
  String? get currentUserId;
  Future<void> signInWithGoogle();
  Future<void> signOut();

  /// A one-off message to show after sign-in (demo: Google not configured yet).
  String? takeSignInNotice() => null;

  // ---------- profile & roles ----------
  Future<UserProfile?> fetchProfile();
  Future<UserProfile> updateProfile({
    required String fullName,
    required String phone,
    required String city,
    required String address,
    required String countryCode,
  });
  Future<Set<UserRole>> fetchRoles();
  Future<void> activateRole(UserRole role);

  // ---------- vendor store ----------
  Future<VendorStore?> fetchVendorStore();
  Future<VendorStore> saveVendorStore(VendorStoreInput input);
  Future<List<VendorDocument>> fetchVendorDocuments();
  Future<VendorDocument> uploadVendorDocument({
    required DocumentType type,
    required String fileName,
    required Uint8List bytes,
  });

  // ---------- customer ----------
  Future<void> createRequest(NewRequestInput input);
  Future<List<RequestSummary>> myRequests();
  Future<List<BidView>> requestBids(String requestId);
  Future<String> acceptBid(String bidId); // returns match id
  Future<void> cancelRequest(String requestId);

  // ---------- vendor ----------
  Future<List<FeedItem>> vendorFeed();
  Future<void> placeBid(PlaceBidInput input);
  Future<List<MyBid>> myBids();

  // ---------- after a match ----------
  Future<MatchContact> matchContact(String matchId);

  // ---------- wallet ----------
  Future<WalletInfo> wallet(UserRole role);
  Future<List<WalletTxn>> walletTransactions(UserRole role);
  Future<List<TokenPack>> tokenPacks();

  /// Starts a purchase and resolves with the new balance once the server
  /// has verified the Google Play receipt and credited the tokens.
  Future<int> buyTokens(UserRole role, TokenPack pack);

  // ---------- notifications ----------
  Future<List<AppNotification>> notifications();
  Future<void> markNotificationsRead();

  // ---------- demo-only helpers (no-ops on the live backend) ----------
  Future<void> demoApproveStore() async {}
}
