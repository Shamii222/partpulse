import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum UserRole { customer, vendor }

enum Urgency { urgent, normal, sourcing }

extension UrgencyX on Urgency {
  String get label => switch (this) {
        Urgency.urgent => 'Urgent',
        Urgency.normal => 'Normal',
        Urgency.sourcing => 'Sourcing',
      };

  IconData get icon => switch (this) {
        Urgency.urgent => Icons.bolt_rounded,
        Urgency.normal => Icons.schedule_rounded,
        Urgency.sourcing => Icons.travel_explore_rounded,
      };

  Color get color => switch (this) {
        Urgency.urgent => AppColors.red,
        Urgency.normal => AppColors.yellow,
        Urgency.sourcing => AppColors.blue,
      };

  Color get bg => switch (this) {
        Urgency.urgent => AppColors.redBg,
        Urgency.normal => AppColors.yellowBg,
        Urgency.sourcing => AppColors.blueBg,
      };

  String get db => name; // urgent | normal | sourcing

  static Urgency fromDb(String? v) =>
      Urgency.values.firstWhere((u) => u.name == v, orElse: () => Urgency.normal);
}

enum PartCondition { newPart, used, reconditioned, any }

extension PartConditionX on PartCondition {
  String get label => switch (this) {
        PartCondition.newPart => 'New',
        PartCondition.used => 'Used',
        PartCondition.reconditioned => 'Reconditioned',
        PartCondition.any => 'Any',
      };

  String get db => this == PartCondition.newPart ? 'new' : name;

  static PartCondition fromDb(String? v) => v == 'new'
      ? PartCondition.newPart
      : PartCondition.values.firstWhere((c) => c.name == v, orElse: () => PartCondition.any);
}

enum RequestStatus { open, matched, expired, cancelled }

RequestStatus requestStatusFromDb(String? v) =>
    RequestStatus.values.firstWhere((s) => s.name == v, orElse: () => RequestStatus.open);

enum BidStatus { pending, accepted, rejected, expired, withdrawn }

BidStatus bidStatusFromDb(String? v) =>
    BidStatus.values.firstWhere((s) => s.name == v, orElse: () => BidStatus.pending);

enum VendorStatus { draft, pendingReview, approved, rejected, suspended }

extension VendorStatusX on VendorStatus {
  String get db => switch (this) {
        VendorStatus.pendingReview => 'pending_review',
        _ => name,
      };
  String get label => switch (this) {
        VendorStatus.draft => 'Not submitted',
        VendorStatus.pendingReview => 'Under review',
        VendorStatus.approved => 'Verified',
        VendorStatus.rejected => 'Rejected — re-upload document',
        VendorStatus.suspended => 'Suspended',
      };
  static VendorStatus fromDb(String? v) =>
      VendorStatus.values.firstWhere((s) => s.db == v, orElse: () => VendorStatus.draft);
}

/// Business registration documents accepted for vendor verification (Pakistan).
enum DocumentType { fbrNtn, secpIncorporation, chamberMembership, noc, tradeLicense, other }

extension DocumentTypeX on DocumentType {
  String get label => switch (this) {
        DocumentType.fbrNtn => 'FBR NTN / Sales-tax certificate',
        DocumentType.secpIncorporation => 'SECP incorporation certificate',
        DocumentType.chamberMembership => 'Chamber of Commerce membership',
        DocumentType.noc => 'NOC (market association / authority)',
        DocumentType.tradeLicense => 'Trade / shop licence',
        DocumentType.other => 'Other business registration',
      };
  String get db => switch (this) {
        DocumentType.fbrNtn => 'fbr_ntn',
        DocumentType.secpIncorporation => 'secp_incorporation',
        DocumentType.chamberMembership => 'chamber_membership',
        DocumentType.noc => 'noc',
        DocumentType.tradeLicense => 'trade_license',
        DocumentType.other => 'other',
      };
  static DocumentType fromDb(String? v) =>
      DocumentType.values.firstWhere((d) => d.db == v, orElse: () => DocumentType.other);
}

enum BusinessType { retail, online, workshop, importer, salvage }

extension BusinessTypeX on BusinessType {
  String get label => switch (this) {
        BusinessType.retail => 'Retail Shop',
        BusinessType.online => 'Online Seller',
        BusinessType.workshop => 'Workshop',
        BusinessType.importer => 'Importer',
        BusinessType.salvage => 'Salvage Yard',
      };

  IconData get icon => switch (this) {
        BusinessType.retail => Icons.storefront_rounded,
        BusinessType.online => Icons.language_rounded,
        BusinessType.workshop => Icons.build_rounded,
        BusinessType.importer => Icons.local_shipping_rounded,
        BusinessType.salvage => Icons.recycling_rounded,
      };
}

enum DeliveryRadius { local, provincial, nationwide, international }

extension DeliveryRadiusX on DeliveryRadius {
  String get label => switch (this) {
        DeliveryRadius.local => 'Local (my city)',
        DeliveryRadius.provincial => 'Province-wide',
        DeliveryRadius.nationwide => 'Nationwide',
        DeliveryRadius.international => 'International',
      };
  String get db => name;
  static DeliveryRadius fromDb(String? v) =>
      DeliveryRadius.values.firstWhere((d) => d.name == v, orElse: () => DeliveryRadius.local);
}

const kDeliveryTimes = <String>['Same day', '1-2 days', '3-5 days', '1-2 weeks'];
const kWarrantyOptions = <int>[0, 1, 3, 6, 12];
const kReturnPolicies = <String>['No return', '3 days', '7 days', '14 days'];

enum InventorySize { small, medium, large, sourcingOnly }

extension InventorySizeX on InventorySize {
  String get label => switch (this) {
        InventorySize.small => 'Small',
        InventorySize.medium => 'Medium',
        InventorySize.large => 'Large',
        InventorySize.sourcingOnly => 'Sourcing-only',
      };
}

enum Availability { inStock, hours, days }

extension AvailabilityX on Availability {
  String get label => switch (this) {
        Availability.inStock => 'In Stock',
        Availability.hours => 'Ready in Hours',
        Availability.days => 'Days (Sourcing)',
      };
}

class PartCategory {
  final String name;
  final IconData icon;
  const PartCategory(this.name, this.icon);
}

const kPartCategories = <PartCategory>[
  PartCategory('Brake System', Icons.tire_repair_rounded),
  PartCategory('Engine Parts', Icons.settings_rounded),
  PartCategory('Cooling', Icons.ac_unit_rounded),
  PartCategory('Electrical', Icons.electrical_services_rounded),
  PartCategory('Body & Glass', Icons.directions_car_rounded),
  PartCategory('Exhaust', Icons.air_rounded),
  PartCategory('Suspension', Icons.height_rounded),
  PartCategory('Fuel System', Icons.local_gas_station_rounded),
  PartCategory('ECU / Sensors', Icons.memory_rounded),
  PartCategory('Transmission', Icons.settings_input_component_rounded),
  PartCategory('Lighting', Icons.lightbulb_rounded),
  PartCategory('Interior', Icons.airline_seat_recline_normal_rounded),
];

const kVehicleBrands = <String>[
  'Toyota', 'Honda', 'Suzuki', 'Hyundai', 'Kia', 'Changan', 'MG', 'Nissan',
  'Daihatsu', 'Mitsubishi', 'BMW', 'Mercedes', 'Audi', 'Haval', 'Proton', 'Ford',
];

/// Cities used for matching vendors to requests. Vendors type their market/area name.
const kCities = <String>[
  'Karachi', 'Lahore', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Multan', 'Peshawar',
  'Quetta', 'Hyderabad', 'Gujranwala', 'Sialkot', 'Sargodha', 'Bahawalpur', 'Sukkur',
  'Abbottabad', 'Mardan',
];

const kBusinessTypes = <String>['Retail Shop', 'Online Seller', 'Workshop', 'Importer', 'Salvage Yard'];
const kInventorySizes = <String>['Small', 'Medium', 'Large', 'Sourcing-only'];
const kCurrencySymbol = 'Rs';
