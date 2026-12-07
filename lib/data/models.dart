import 'package:partpulse/models/countries.dart';
import 'package:partpulse/models/enums.dart';

/// Thrown by every backend call. [code] matches the codes raised in
/// supabase/migrations/*_functions.sql (e.g. INSUFFICIENT_TOKENS).
class BackendException implements Exception {
  final String code;
  final String message;
  const BackendException(this.code, [this.message = '']);

  /// Text that is safe to show to the user.
  String get friendly => switch (code) {
        'NOT_AUTHENTICATED' => 'Please sign in again.',
        'PROFILE_INCOMPLETE' => 'Please complete your profile first.',
        'ROLE_REQUIRED' => 'Switch to the right role first.',
        'INSUFFICIENT_TOKENS' => 'Not enough tokens. Please top up your wallet.',
        'VENDOR_NOT_LIVE' => 'Your store goes live after your business document is verified.',
        'REQUEST_CLOSED' => 'This request is no longer open.',
        'BID_CLOSED' => 'This bid has expired or was already decided.',
        'ALREADY_BID' => 'You have already sent a bid for this request.',
        'FIELD_LOCKED' => message.isNotEmpty ? message : 'This field is locked after verification.',
        'NOT_ALLOWED' => 'You are not allowed to do that.',
        'INVALID_INPUT' => message.isNotEmpty ? message : 'Please check the details you entered.',
        'PURCHASE_CANCELLED' => 'Purchase cancelled.',
        'BILLING_UNAVAILABLE' => 'Google Play billing is not available on this device.',
        _ => message.isNotEmpty ? message : 'Something went wrong. Please try again.',
      };

  /// Parses "CODE: detail" messages coming from Postgres.
  factory BackendException.fromMessage(String raw) {
    final m = RegExp(r'^([A-Z_]{3,})(?::\s*(.*))?$', dotAll: true).firstMatch(raw.trim());
    if (m == null) return BackendException('UNKNOWN', raw);
    return BackendException(m.group(1)!, m.group(2) ?? '');
  }

  @override
  String toString() => 'BackendException($code, $message)';
}

class UserProfile {
  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String? city;
  final String? address;
  final String? avatarUrl;
  final String countryCode; // ISO country, decides currency + phone format

  const UserProfile({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    this.city,
    this.address,
    this.avatarUrl,
    this.countryCode = 'PK',
  });

  Country get country => countryOf(countryCode);

  bool get isComplete =>
      (fullName?.trim().isNotEmpty ?? false) &&
      (phone?.trim().isNotEmpty ?? false) &&
      (city?.trim().isNotEmpty ?? false) &&
      (address?.trim().isNotEmpty ?? false);

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        id: m['id'] as String,
        email: (m['email'] ?? '') as String,
        fullName: m['full_name'] as String?,
        phone: m['phone'] as String?,
        city: m['city'] as String?,
        address: m['address'] as String?,
        avatarUrl: m['avatar_url'] as String?,
        countryCode: (m['country_code'] ?? 'PK') as String,
      );

  UserProfile copyWith({String? fullName, String? phone, String? city, String? address, String? countryCode}) =>
      UserProfile(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        city: city ?? this.city,
        address: address ?? this.address,
        avatarUrl: avatarUrl,
        countryCode: countryCode ?? this.countryCode,
      );
}

/// Everything the vendor fills in during setup (and later edits).
class VendorStoreInput {
  final String businessName;
  final String businessType;
  final int? establishedYear;
  final String whatsapp;
  final String market;
  final String city;
  final String shopAddress;
  final DeliveryRadius deliveryRadius;
  final String deliveryTime;
  final String inventorySize;
  final Set<PartCondition> conditions;
  final Set<String> categories;
  final Set<String> brands;

  const VendorStoreInput({
    required this.businessName,
    required this.businessType,
    required this.establishedYear,
    required this.whatsapp,
    required this.market,
    required this.city,
    required this.shopAddress,
    required this.deliveryRadius,
    required this.deliveryTime,
    required this.inventorySize,
    required this.conditions,
    required this.categories,
    required this.brands,
  });
}

class VendorStore {
  final VendorStoreInput details;
  final VendorStatus status;
  final bool isLive;
  final double rating;
  final int ratingCount;

  const VendorStore({
    required this.details,
    required this.status,
    required this.isLive,
    this.rating = 0,
    this.ratingCount = 0,
  });

  /// Business name, WhatsApp, city and shop address cannot be edited once
  /// the store is submitted for review (mirrors the database rule).
  bool get contactLocked =>
      status == VendorStatus.pendingReview || status == VendorStatus.approved || status == VendorStatus.suspended;
}

class VendorDocument {
  final String id;
  final DocumentType type;
  final String fileName;
  final String status; // pending | approved | rejected
  final String? rejectionReason;
  final DateTime uploadedAt;

  const VendorDocument({
    required this.id,
    required this.type,
    required this.fileName,
    required this.status,
    this.rejectionReason,
    required this.uploadedAt,
  });
}

class NewRequestInput {
  final String make;
  final String model;
  final int year;
  final String? trim;
  final String? engine;
  final String category;
  final String partName;
  final String? description;
  final PartCondition condition;
  final Urgency urgency;
  final String? broadcastCity; // null = nationwide

  const NewRequestInput({
    required this.make,
    required this.model,
    required this.year,
    this.trim,
    this.engine,
    required this.category,
    required this.partName,
    this.description,
    required this.condition,
    required this.urgency,
    this.broadcastCity,
  });
}

/// A customer's own request as shown on the customer home screen.
class RequestSummary {
  final String id;
  final String partName;
  final String category;
  final String vehicle;
  final PartCondition condition;
  final Urgency urgency;
  final String area;
  final RequestStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int activeBids;
  final String? matchId;

  const RequestSummary({
    required this.id,
    required this.partName,
    required this.category,
    required this.vehicle,
    required this.condition,
    required this.urgency,
    required this.area,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    required this.activeBids,
    this.matchId,
  });
}

/// A bid as the CUSTOMER sees it: anonymous label, no vendor identity.
class BidView {
  final String id;
  final String vendorLabel; // "Vendor A"
  final double price;
  final String currency;
  final PartCondition condition;
  final String availability;
  final String? deliveryTime;
  final int warrantyMonths;
  final String? returnPolicy;
  final String? note;
  final double vendorRating;
  final int vendorReviews;
  final bool vendorVerified;
  final BidStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;

  const BidView({
    required this.id,
    required this.vendorLabel,
    required this.price,
    required this.currency,
    required this.condition,
    required this.availability,
    this.deliveryTime,
    required this.warrantyMonths,
    this.returnPolicy,
    this.note,
    required this.vendorRating,
    required this.vendorReviews,
    required this.vendorVerified,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });
}

/// An open request as the VENDOR sees it: no customer name/phone/address.
class FeedItem {
  final String requestId;
  final String partName;
  final String category;
  final String vehicle;
  final PartCondition condition;
  final Urgency urgency;
  final String area;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int bidCount;
  final String? myBidId;

  /// null = the request fits this store. Otherwise a short reason shown to the
  /// vendor, e.g. "Your store doesn't sell Cooling parts". Vendors still see
  /// every request and may bid anyway after a warning.
  final String? mismatch;

  /// Demo only: the request was posted by this same user in customer mode.
  final bool ownDemoRequest;

  const FeedItem({
    required this.requestId,
    required this.partName,
    required this.category,
    required this.vehicle,
    required this.condition,
    required this.urgency,
    required this.area,
    required this.createdAt,
    required this.expiresAt,
    required this.bidCount,
    this.myBidId,
    this.mismatch,
    this.ownDemoRequest = false,
  });
}

class PlaceBidInput {
  final String requestId;
  final double price;
  final PartCondition condition;
  final String availability;
  final String deliveryTime;
  final int warrantyMonths;
  final String returnPolicy;
  final String? note;

  const PlaceBidInput({
    required this.requestId,
    required this.price,
    required this.condition,
    required this.availability,
    required this.deliveryTime,
    required this.warrantyMonths,
    required this.returnPolicy,
    this.note,
  });
}

class MyBid {
  final String id;
  final String requestId;
  final String partName;
  final String vehicle;
  final double price;
  final String currency;
  final BidStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? matchId;

  const MyBid({
    required this.id,
    required this.requestId,
    required this.partName,
    required this.vehicle,
    required this.price,
    this.currency = 'PKR',
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.matchId,
  });
}

/// Contact details released only after a bid is accepted.
class MatchContact {
  final UserRole otherRole;
  final String displayName;
  final String? phone;
  final String? whatsapp;
  final String? city;
  final String? address;
  final bool verified;
  final String partName;
  final double agreedPrice;
  final String currency;

  const MatchContact({
    required this.otherRole,
    required this.displayName,
    this.phone,
    this.whatsapp,
    this.city,
    this.address,
    required this.verified,
    required this.partName,
    required this.agreedPrice,
    this.currency = 'PKR',
  });

  /// WhatsApp button is enabled only if the other side gave a WhatsApp number.
  bool get canWhatsApp => (whatsapp ?? '').isNotEmpty;
}

class WalletInfo {
  final int balance;
  final int expiringSoon; // tokens expiring in the next 7 days
  final DateTime? nextExpiry;
  const WalletInfo({required this.balance, this.expiringSoon = 0, this.nextExpiry});
}

class WalletTxn {
  final String type; // signup_bonus | purchase | bid_spend | accept_spend | expiry | refund | admin_adjust
  final int amount;
  final int balanceAfter;
  final String? note;
  final DateTime createdAt;

  const WalletTxn({
    required this.type,
    required this.amount,
    required this.balanceAfter,
    this.note,
    required this.createdAt,
  });

  String get title => switch (type) {
        'signup_bonus' => 'Welcome bonus',
        'purchase' => 'Tokens purchased',
        'bid_spend' => 'Bid placed',
        'accept_spend' => 'Quote accepted',
        'expiry' => 'Tokens expired',
        'refund' => 'Refund',
        _ => 'Adjustment',
      };
}

class TokenPack {
  final String productId; // Google Play product id
  final int tokens;
  final String label;
  final String? price; // localized price from Google Play (null in demo)

  const TokenPack({required this.productId, required this.tokens, required this.label, this.price});

  TokenPack withPrice(String p) => TokenPack(productId: productId, tokens: tokens, label: label, price: p);
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic> data;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.data = const {},
  });
}

/// Pricing rules — mirror of public.app_settings (loaded from the server).
class AppRules {
  final int signupBonus;
  final int vendorBidCost;
  final int customerAcceptCost;
  final Duration bidTtl;
  final Duration tokenTtl;

  const AppRules({
    this.signupBonus = 50,
    this.vendorBidCost = 25,
    this.customerAcceptCost = 5,
    this.bidTtl = const Duration(days: 3),
    this.tokenTtl = const Duration(days: 60),
  });
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  return '${d.inDays}d ago';
}

String timeLeft(DateTime t) {
  final d = t.difference(DateTime.now());
  if (d.isNegative) return 'expired';
  if (d.inHours < 1) return '${d.inMinutes}m left';
  if (d.inHours < 24) return '${d.inHours}h left';
  return '${d.inDays}d ${d.inHours % 24}h left';
}

/// Formats a price in the given ISO currency (default PKR): 18500 -> "Rs 18,500".
String formatPrice(num v, [String? currency]) {
  final s = v.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(',');
  }
  return '${currencySymbol(currency ?? 'PKR')} ${buf.toString()}';
}
