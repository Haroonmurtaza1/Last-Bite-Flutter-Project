import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'dart:typed_data';

import 'package:lastbite/core/models.dart';
import 'package:lastbite/core/map_links.dart';
import 'package:lastbite/core/route_service.dart';
import 'package:lastbite/features/claims/claim_service.dart';
import 'package:lastbite/features/customer/customer_home.dart';
import 'package:lastbite/features/reminders/reminder_service.dart';
import 'package:lastbite/features/shops/shop_home.dart';

void main() {
  test('pickup code round trips without losing IDs or token', () {
    const code = PickupCode(
      bagId: 'bagA',
      slotId: 'slotB',
      token: '0123456789abcdef',
    );
    final decoded = PickupCode.parse(code.encode());
    expect(decoded.bagId, code.bagId);
    expect(decoded.slotId, code.slotId);
    expect(decoded.token, code.token);
  });

  test('a non-LastBite code is rejected', () {
    expect(
      () => PickupCode.parse('https://example.com/claim'),
      throwsFormatException,
    );
    expect(
      () => PickupCode.parse('lastbite:bag::token'),
      throwsFormatException,
    );
  });

  test('offer rejects impossible quantity or price', () {
    final start = DateTime.now().add(const Duration(hours: 1));
    final end = start.add(const Duration(hours: 1));
    expect(
      () => OfferDraft(
        category: 'bakery',
        originalPricePkr: 500,
        pricePkr: 250,
        quantity: 0,
        pickupStart: start,
        pickupEnd: end,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => OfferDraft(
        category: 'bakery',
        originalPricePkr: 100,
        pricePkr: 250,
        quantity: 5,
        pickupStart: start,
        pickupEnd: end,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      throwsArgumentError,
    );
  });

  test('valid offer accepts custom category and bag details within limits', () {
    final start = DateTime.now().add(const Duration(hours: 1));
    final end = start.add(const Duration(hours: 1));
    expect(
      () => OfferDraft(
        category: 'Fast Food',
        details: '2 burgers, fries, and 1 brownie',
        originalPricePkr: 800,
        pricePkr: 350,
        quantity: 5,
        pickupStart: start,
        pickupEnd: end,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      returnsNormally,
    );
    expect(
      () => OfferDraft(
        category: '   ',
        originalPricePkr: 800,
        pricePkr: 350,
        quantity: 5,
        pickupStart: start,
        pickupEnd: end,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => OfferDraft(
        category: 'Meals',
        details: 'x' * 301,
        originalPricePkr: 800,
        pricePkr: 350,
        quantity: 5,
        pickupStart: start,
        pickupEnd: end,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      throwsArgumentError,
    );
  });

  test('city matching ignores case and repeated spaces', () {
    expect(
      normalizeCity('  Dera   Ghazi Khan '),
      normalizeCity('dera ghazi khan'),
    );
    expect(sameCity(' Lahore ', 'lahore'), isTrue);
    expect(sameCity('Lahore', 'Karachi'), isFalse);
    expect(sameCity('', ''), isFalse);
  });

  test('new offers require a photo', () {
    final start = DateTime.now().add(const Duration(hours: 1));
    expect(
      () => OfferDraft(
        category: 'bakery',
        originalPricePkr: 500,
        pricePkr: 250,
        quantity: 1,
        pickupStart: start,
        pickupEnd: start.add(const Duration(hours: 1)),
      ).validate(),
      throwsArgumentError,
    );
  });

  test('Google Maps links use the saved shop coordinates', () {
    expect(
      shopMapUri(31.5204, 74.3587).queryParameters['query'],
      '31.5204,74.3587',
    );
    expect(
      shopDirectionsUri(31.5204, 74.3587).queryParameters['destination'],
      '31.5204,74.3587',
    );
  });

  test('availableSlotCountsByBag separates paid and free available slots', () {
    final slots = [
      {'bagId': 'bag1', 'mode': 'paid', 'status': 'available'},
      {'bagId': 'bag1', 'mode': 'paid', 'status': 'reserved'},
      {'bagId': 'bag1', 'mode': 'free', 'status': 'available'},
      {'bagId': 'bag2', 'mode': 'free', 'status': 'available'},
      {'bagId': 'bag3', 'mode': 'paid', 'status': 'collected'},
    ];

    final paidCounts = availableSlotCountsByBag(slots, mode: 'paid');
    final freeCounts = availableSlotCountsByBag(slots, mode: 'free');

    expect(paidCounts, {'bag1': 1});
    expect(freeCounts, {'bag1': 1, 'bag2': 1});
  });

  test(
    'shop dashboard derives sales, donations and income from collected slots',
    () {
      final bagsById = {
        'bag1': {'pricePkr': 300, 'originalPricePkr': 600},
        'bag2': {'pricePkr': 450, 'originalPricePkr': 900},
      };
      final slots = [
        {'bagId': 'bag1', 'mode': 'paid', 'status': 'collected'},
        {'bagId': 'bag1', 'mode': 'paid', 'status': 'reserved'},
        {'bagId': 'bag1', 'mode': 'free', 'status': 'collected'},
        {'bagId': 'bag2', 'mode': 'paid', 'status': 'collected'},
        {'bagId': 'bag2', 'mode': 'free', 'status': 'available'},
      ];

      final summary = ShopDashboardSummary.fromRecords(
        slots: slots,
        bagsById: bagsById,
      );

      expect(summary.collectedSales, 2);
      expect(summary.collectedDonations, 1);
      expect(summary.totalCollected, 3);
      expect(summary.estimatedIncomePkr, 750);
      expect(summary.originalValueSavedPkr, 2100);
    },
  );

  test('reminderTimeFor schedules 15 minutes before future pickup or falls back safely', () {
    final now = DateTime(2026, 12, 18, 17, 0);
    final futureStart = DateTime(2026, 12, 18, 19, 0);
    final futureEnd = DateTime(2026, 12, 18, 20, 0);

    expect(
      ReminderService.reminderTimeFor(
        pickupStart: futureStart,
        pickupEnd: futureEnd,
        now: now,
      ),
      DateTime(2026, 12, 18, 18, 45),
    );

    final soonStart = DateTime(2026, 12, 18, 17, 5);
    expect(
      ReminderService.reminderTimeFor(
        pickupStart: soonStart,
        pickupEnd: futureEnd,
        now: now,
      ),
      soonStart,
    );

    final activeStart = DateTime(2026, 12, 18, 16, 30);
    expect(
      ReminderService.reminderTimeFor(
        pickupStart: activeStart,
        pickupEnd: futureEnd,
        now: now,
      ),
      now.add(const Duration(seconds: 10)),
    );
  });

  test('osrmRouteUri formats lng,lat coordinates with geojson geometry', () {
    final uri = osrmRouteUri(
      const LatLng(31.5204, 74.3587),
      const LatLng(31.5500, 74.3800),
    );
    expect(uri.host, 'router.project-osrm.org');
    expect(uri.path, '/route/v1/driving/74.3587,31.5204;74.38,31.55');
    expect(uri.queryParameters['geometries'], 'geojson');
    expect(uri.queryParameters['overview'], 'full');
  });

  test('parseOsrmRoute converts geojson points and validates payload', () {
    final route = parseOsrmRoute({
      'routes': [
        {
          'distance': 4250.0,
          'duration': 540.0,
          'geometry': {
            'coordinates': [
              [74.3587, 31.5204],
              [74.3700, 31.5350],
              [74.3800, 31.5500],
            ],
          },
        },
      ],
    });

    expect(route.distanceKm, closeTo(4.25, 0.0001));
    expect(route.durationMin, closeTo(9.0, 0.0001));
    expect(route.points, [
      const LatLng(31.5204, 74.3587),
      const LatLng(31.5350, 74.3700),
      const LatLng(31.5500, 74.3800),
    ]);

    expect(() => parseOsrmRoute({'routes': []}), throwsFormatException);
    expect(
      () => parseOsrmRoute({
        'routes': [
          {
            'distance': 100,
            'duration': 10,
            'geometry': {'coordinates': []},
          },
        ],
      }),
      throwsFormatException,
    );
    expect(() => parseOsrmRoute({}), throwsFormatException);
  });

  test('UserRole includes admin and CharityDocumentDraft validates inputs', () {
    expect(UserRole.values, contains(UserRole.admin));
    expect(UserRole.admin.value, 'admin');

    expect(
      () => CharityDocumentDraft(
        title: '   ',
        documentBytes: Uint8List.fromList([1, 2, 3]),
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => CharityDocumentDraft(title: 'NGO Certificate').validate(),
      throwsArgumentError,
    );
    expect(
      () => CharityDocumentDraft(
        title: 'NGO Certificate',
        documentBytes: Uint8List(160 * 1024 + 1),
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => CharityDocumentDraft(
        title: 'NGO Certificate',
        documentBytes: Uint8List.fromList([255, 216, 255]),
      ).validate(),
      returnsNormally,
    );
  });

  test('clampClaimQuantity keeps quantity strictly within available stock', () {
    expect(clampClaimQuantity(1, 0), 0);
    expect(clampClaimQuantity(5, 0), 0);
    expect(clampClaimQuantity(0, 4), 1);
    expect(clampClaimQuantity(-2, 4), 1);
    expect(clampClaimQuantity(3, 4), 3);
    expect(clampClaimQuantity(8, 4), 4);
    expect(clampClaimQuantity(60, 75), 50);
  });

  test('signup and profile validators reject junk input and accept valid values', () {
    expect(validateDisplayName(',.....'), isNotNull);
    expect(validateDisplayName('   '), isNotNull);
    expect(validateDisplayName('12345'), isNotNull);
    expect(validateDisplayName('A'), isNotNull);
    expect(validateDisplayName('Muhammad Haroon'), isNull);
    expect(validateDisplayName('Shop 1'), isNull);
    expect(validateDisplayName("Al-Madina's Bakery"), isNull);

    expect(validateCityName('.....'), isNotNull);
    expect(validateCityName('1234'), isNotNull);
    expect(validateCityName(''), isNotNull);
    expect(validateCityName('Lahore'), isNull);
    expect(validateCityName('Dera Ghazi Khan'), isNull);

    expect(validateEmailAddress('a@b.'), isNotNull);
    expect(validateEmailAddress('..@test.com'), isNotNull);
    expect(validateEmailAddress('notanemail'), isNotNull);
    expect(validateEmailAddress('haroon@example.com'), isNull);
    expect(validateEmailAddress('shop1@lastbite.pk'), isNull);

    expect(validateNewPassword('........'), isNotNull);
    expect(validateNewPassword('abcdefgh'), isNotNull);
    expect(validateNewPassword('12345678'), isNotNull);
    expect(validateNewPassword('abc123'), isNotNull);
    expect(validateNewPassword('LastBite1'), isNull);
    expect(validateNewPassword('pass1234'), isNull);
  });
}
