import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:partpulse/data/local_backend.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/countries.dart';
import 'package:partpulse/models/enums.dart';

/// Business-rule tests against the in-memory backend (same rules as the
/// Supabase SQL functions). Run with:  flutter test
void main() {
  Future<LocalBackend> signedIn() async {
    final b = LocalBackend();
    await b.init();
    await b.signInWithGoogle();
    await b.updateProfile(fullName: 'Ali Khan', phone: '0300 1234567', city: 'Karachi', address: 'House 1, Gulshan', countryCode: 'PK');
    return b;
  }

  const store = VendorStoreInput(
    businessName: 'AutoPlus',
    businessType: 'Retail Shop',
    establishedYear: 2015,
    whatsapp: '0321 1111111',
    market: 'Main market',
    city: 'Karachi',
    shopAddress: 'Shop 5',
    deliveryRadius: DeliveryRadius.nationwide,
    deliveryTime: '1-2 days',
    inventorySize: 'Medium',
    conditions: {PartCondition.newPart},
    categories: {'Brake System', 'Electrical', 'Lighting'},
    brands: {},
  );

  test('profile must be complete before choosing a role', () async {
    final b = LocalBackend();
    await b.init();
    await b.signInWithGoogle();
    expect(() => b.activateRole(UserRole.customer), throwsA(isA<BackendException>()));
  });

  test('phone is normalised to +92 format', () async {
    final b = await signedIn();
    expect((await b.fetchProfile())!.phone, '+923001234567');
    expect(() => normalizePhone('12345', countryOf('PK')), throwsA(isA<BackendException>()));
    expect(normalizePhone('050 123 4567', countryOf('AE')), '+971501234567');
    expect(normalizePhone('+44 7700 900123', countryOf('GB')), '+447700900123');
  });

  test('each role starts with 50 tokens', () async {
    final b = await signedIn();
    await b.activateRole(UserRole.customer);
    await b.activateRole(UserRole.vendor);
    expect((await b.wallet(UserRole.customer)).balance, 50);
    expect((await b.wallet(UserRole.vendor)).balance, 50);
  });

  test('vendor cannot bid before verification; bid costs 25; third bid needs top-up', () async {
    final b = await signedIn();
    await b.activateRole(UserRole.vendor);
    await b.saveVendorStore(store);
    final feed = await b.vendorFeed();
    expect(feed, isNotEmpty);
    // customer details are never part of a feed item
    expect(feed.first.area, isNot(contains('House')));

    PlaceBidInput bidOn(String id) => PlaceBidInput(
        requestId: id, price: 9000, condition: PartCondition.newPart, availability: 'In Stock',
        deliveryTime: 'Same day', warrantyMonths: 3, returnPolicy: '7 days');

    await expectLater(b.placeBid(bidOn(feed[0].requestId)),
        throwsA(predicate((e) => e is BackendException && e.code == 'VENDOR_NOT_LIVE')));

    await b.uploadVendorDocument(type: DocumentType.fbrNtn, fileName: 'ntn.pdf', bytes: Uint8ListStub.empty);
    await b.demoApproveStore();
    await b.placeBid(bidOn(feed[0].requestId));
    expect((await b.wallet(UserRole.vendor)).balance, 25);

    await expectLater(b.placeBid(bidOn(feed[0].requestId)),
        throwsA(predicate((e) => e is BackendException && e.code == 'ALREADY_BID')));

    await b.placeBid(bidOn(feed[1].requestId));
    expect((await b.wallet(UserRole.vendor)).balance, 0);
    await expectLater(b.placeBid(bidOn(feed[2].requestId)),
        throwsA(predicate((e) => e is BackendException && e.code == 'INSUFFICIENT_TOKENS')));

    final packs = await b.tokenPacks();
    await b.buyTokens(UserRole.vendor, packs.first);
    expect((await b.wallet(UserRole.vendor)).balance, 50);
  });

  test('vendor sees every request (with a note if it does not fit) and, in demo, their own request', () async {
    final b = await signedIn();
    await b.activateRole(UserRole.customer);
    await b.activateRole(UserRole.vendor);
    await b.saveVendorStore(store); // sells Brake / Electrical / Lighting only

    var feed = await b.vendorFeed();
    final radiator = feed.firstWhere((f) => f.partName == 'Radiator');
    expect(radiator.mismatch, contains('Cooling'));
    expect(feed.first.mismatch, isNull); // fitting requests come first

    await b.createRequest(const NewRequestInput(
      make: 'Suzuki', model: 'Mehran', year: 2015, category: 'Cooling', partName: 'Water pump',
      condition: PartCondition.any, urgency: Urgency.normal, broadcastCity: 'Karachi',
    ));
    feed = await b.vendorFeed();
    final own = feed.firstWhere((f) => f.partName == 'Water pump');
    expect(own.ownDemoRequest, isTrue);

    await b.uploadVendorDocument(type: DocumentType.fbrNtn, fileName: 'ntn.pdf', bytes: Uint8ListStub.empty);
    await b.demoApproveStore();
    await b.placeBid(PlaceBidInput(
        requestId: own.requestId, price: 4200, condition: PartCondition.newPart, availability: 'In Stock',
        deliveryTime: 'Same day', warrantyMonths: 0, returnPolicy: '7 days'));

    final reqId = (await b.myRequests()).firstWhere((r) => r.partName == 'Water pump').id;
    final bids = await b.requestBids(reqId);
    expect(bids.single.price, 4200);
    await b.acceptBid(bids.single.id);

    final mine = (await b.myBids()).firstWhere((x) => x.requestId == reqId);
    expect(mine.status, BidStatus.accepted);
    expect((await b.matchContact(mine.matchId!)).displayName, 'Ali Khan');
  });

  test('verified vendor cannot change WhatsApp or address', () async {
    final b = await signedIn();
    await b.activateRole(UserRole.vendor);
    await b.saveVendorStore(store);
    await b.uploadVendorDocument(type: DocumentType.noc, fileName: 'noc.jpg', bytes: Uint8ListStub.empty);
    final changed = VendorStoreInput(
      businessName: store.businessName, businessType: store.businessType, establishedYear: 2015,
      whatsapp: '0333 9999999', market: store.market, city: store.city, shopAddress: store.shopAddress,
      deliveryRadius: store.deliveryRadius, deliveryTime: store.deliveryTime, inventorySize: store.inventorySize,
      conditions: store.conditions, categories: store.categories, brands: store.brands,
    );
    await expectLater(b.saveVendorStore(changed),
        throwsA(predicate((e) => e is BackendException && e.code == 'FIELD_LOCKED')));
    await expectLater(
        b.updateProfile(fullName: 'Ali Khan', phone: '0300 1234567', city: 'Karachi', address: 'Somewhere else', countryCode: 'PK'),
        throwsA(predicate((e) => e is BackendException && e.code == 'FIELD_LOCKED')));
  });

  test('BackendException parses Postgres messages', () {
    final e = BackendException.fromMessage('INSUFFICIENT_TOKENS: need 25, have 0');
    expect(e.code, 'INSUFFICIENT_TOKENS');
    expect(e.friendly, contains('top up'));
  });

  test('bids are priced in the vendor country currency', () async {
    final b = LocalBackend();
    await b.init();
    await b.signInWithGoogle();
    await b.updateProfile(
        fullName: 'Omar', phone: '050 123 4567', city: 'Dubai', address: 'Villa 3, Al Barsha', countryCode: 'AE');
    await b.activateRole(UserRole.vendor);
    await b.saveVendorStore(const VendorStoreInput(
      businessName: 'Dubai Parts', businessType: 'Retail Shop', establishedYear: 2012, whatsapp: '055 765 4321',
      market: 'Al Quoz', city: 'Dubai', shopAddress: 'Shop 8', deliveryRadius: DeliveryRadius.local,
      deliveryTime: 'Same day', inventorySize: 'Medium', conditions: {PartCondition.newPart},
      categories: {'Brake System'}, brands: {},
    ));
    await b.uploadVendorDocument(type: DocumentType.tradeLicense, fileName: 'tl.pdf', bytes: Uint8ListStub.empty);
    await b.demoApproveStore();
    final feed = await b.vendorFeed();
    expect(feed.map((f) => f.partName), ['Brake discs']); // only the UAE request
    await b.placeBid(PlaceBidInput(
        requestId: feed.first.requestId, price: 950, condition: PartCondition.newPart, availability: 'In Stock',
        deliveryTime: 'Same day', warrantyMonths: 3, returnPolicy: '7 days'));
    expect((await b.myBids()).first.currency, 'AED');
    expect(formatPrice(950, 'AED'), 'AED 950');
  });

  test('price formatting', () {
    expect(formatPrice(18500), 'Rs 18,500');
    expect(formatPrice(1000000), 'Rs 1,000,000');
    expect(formatPrice(25, 'GBP'), '£ 25');
  });
}

class Uint8ListStub {
  static final empty = Uint8List(0);
}
