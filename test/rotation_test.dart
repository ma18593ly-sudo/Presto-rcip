import 'package:flutter_test/flutter_test.dart';
import 'package:presto_rcip/models.dart';
import 'package:presto_rcip/rotation_service.dart';

void main() {
  group('RotationService 2/2/2', () {
    test('slots 0-1 day, 2-3 night, 4-5 rest', () {
      expect(RotationService.shiftForSlot(0), ShiftType.day);
      expect(RotationService.shiftForSlot(1), ShiftType.day);
      expect(RotationService.shiftForSlot(2), ShiftType.night);
      expect(RotationService.shiftForSlot(3), ShiftType.night);
      expect(RotationService.shiftForSlot(4), ShiftType.rest);
      expect(RotationService.shiftForSlot(5), ShiftType.rest);
      expect(RotationService.shiftForSlot(6), ShiftType.day);
      expect(RotationService.shiftForSlot(-1), ShiftType.rest);
    });

    test('anchor 2026-12-01 slot 0 gives night on Dec 3-4', () {
      expect(
        RotationService.shiftForDate(DateTime(2026, 12, 3)),
        ShiftType.night,
      );
      expect(
        RotationService.shiftForDate(DateTime(2026, 12, 4)),
        ShiftType.night,
      );
      expect(
        RotationService.shiftForDate(DateTime(2026, 12, 5)),
        ShiftType.rest,
      );
    });

    test('night days in December 2026 are 10 or 11', () {
      final days = RotationService.nightShiftDaysInMonth(
        year: 2026,
        month: 12,
        anchorDate: RotationService.defaultAnchorDate,
        anchorSlot: RotationService.defaultAnchorSlot,
      );
      expect(days.length, inInclusiveRange(10, 11));
      for (final d in days) {
        expect(RotationService.shiftForDate(d), ShiftType.night);
      }
    });
  });

  group('Monthly budget distribution', () {
    test('one invoice per night day, totals near budget', () {
      final days = RotationService.nightShiftDaysInMonth(
        year: 2026,
        month: 12,
        anchorDate: RotationService.defaultAnchorDate,
        anchorSlot: RotationService.defaultAnchorSlot,
      );
      final invoices = RotationService.distributeMonthlyBudget(
        nightDays: days,
        budgetAmount: 1000,
        deliveryFee: 5,
        restaurants: freshDefaultRestaurants(),
        rotationMode: RestaurantRotationMode.sequential,
        includeDeliveryInBudget: true,
        maxDistinctItemsPerInvoice: 5,
      );

      expect(invoices.length, days.length);
      final total = invoices.fold(0.0, (s, inv) => s + inv.total);
      // Delivery is inside the budget; lines may fall slightly short
      // when no menu price fits the remainder, so allow a wide band.
      expect(total, lessThanOrEqualTo(1000));
      expect(total, greaterThan(700));
      for (final inv in invoices) {
        expect(inv.lines, isNotEmpty);
        expect(inv.orderNumber, isNotEmpty);
        expect(inv.restaurant, isNotNull);
      }
    });

    test('extra invoice is flagged and uses day time', () {
      final inv = RotationService.buildExtraInvoice(
        date: DateTime(2026, 12, 10),
        targetItemsBudget: 100,
        deliveryFee: 5,
        restaurant: freshDefaultRestaurants().first,
        isDayShift: true,
      );
      expect(inv.isExtra, isTrue);
      expect(inv.lines, isNotEmpty);
      expect(inv.total, lessThanOrEqualTo(105));
    });
  });

  group('Included restaurants selection (checkbox logic)', () {
    RestaurantProfile restaurant(String name, {bool withMenu = true}) =>
        RestaurantProfile(
          receiptTitle: 'إيصال',
          name: name,
          address: 'طرابلس',
          menu: withMenu ? [MenuItem(name: 'صنف', price: 10)] : const [],
        );

    test('empty selection resolves to all restaurants with menus', () {
      final restaurants = [restaurant('أ'), restaurant('ب')];
      final resolved = resolveIncludedRestaurants(restaurants, const []);
      expect(resolved.map((r) => r.id), [restaurants[0].id, restaurants[1].id]);
    });

    test('toggling from empty (all) removes only that restaurant', () {
      final restaurants = [restaurant('أ'), restaurant('ب'), restaurant('ج')];
      final next = toggleIncludedRestaurantId(
        restaurants,
        const [],
        restaurants[1].id,
      );
      expect(next, [restaurants[0].id, restaurants[2].id]);
      expect(
        resolveIncludedRestaurants(restaurants, next).map((r) => r.id),
        next,
      );
    });

    test('toggling on adds a restaurant back', () {
      final restaurants = [restaurant('أ'), restaurant('ب'), restaurant('ج')];
      final onlyFirst = [restaurants[0].id];
      final next = toggleIncludedRestaurantId(
        restaurants,
        onlyFirst,
        restaurants[2].id,
      );
      expect(next, [restaurants[0].id, restaurants[2].id]);
    });

    test('unchecking the last included restaurant is blocked', () {
      final restaurants = [restaurant('أ'), restaurant('ب')];
      final onlyFirst = [restaurants[0].id];
      final next = toggleIncludedRestaurantId(
        restaurants,
        onlyFirst,
        restaurants[0].id,
      );
      expect(next, onlyFirst);
      expect(
        resolveIncludedRestaurants(restaurants, next).map((r) => r.id),
        onlyFirst,
      );
    });

    test('rename keeps the stable id in selection and groups', () {
      final restaurants = [restaurant('أ'), restaurant('ب')];
      final originalId = restaurants[0].id;
      restaurants[0].name = 'أ المحدث';
      expect(restaurants[0].id, originalId);
      final group = RestaurantGroup(
        name: 'مجموعة',
        restaurantIds: [originalId],
      );
      expect(
        resolveIncludedRestaurants(
          restaurants,
          group.restaurantIds,
        ).single.name,
        'أ المحدث',
      );
      final restored = RestaurantProfile.fromJson(restaurants[0].toJson());
      expect(restored.id, originalId);
      expect(restored.name, 'أ المحدث');
    });

    test('prune drops deleted, duplicate and menu-less ids', () {
      final restaurants = [restaurant('أ'), restaurant('ب', withMenu: false)];
      expect(
        pruneIncludedIds(restaurants, [
          restaurants[0].id,
          restaurants[0].id,
          'deleted-id',
          restaurants[1].id,
        ]),
        [restaurants[0].id],
      );
    });

    test('stale selection with no match falls back to all', () {
      final restaurants = [restaurant('أ'), restaurant('ب')];
      expect(resolveIncludedRestaurants(restaurants, const ['gone']).length, 2);
    });
  });

  group('Libya phone +218', () {
    test('international and local forms normalize to +218…', () {
      expect(normalizeLibyaPhone('+218912345678'), '+218912345678');
      expect(normalizeLibyaPhone('+218 91 234 5678'), '+218912345678');
      expect(normalizeLibyaPhone('0912345678'), '+218912345678');
      expect(normalizeLibyaPhone('218912345678'), '+218912345678');
      expect(normalizeLibyaPhone('912345678'), '+218912345678');
      expect(normalizeLibyaPhone('00218912345678'), '+218912345678');
      expect(normalizeLibyaPhone(' 091-234-5678 '), '+218912345678');
    });

    test('validity requires +218 followed by 9 digits starting with 9', () {
      expect(isValidLibyaPhone('+218912345678'), isTrue);
      expect(isValidLibyaPhone('0912345678'), isTrue);
      expect(isValidLibyaPhone('912345678'), isTrue);
      expect(isValidLibyaPhone('+218812345678'), isFalse);
      expect(isValidLibyaPhone('09123'), isFalse);
      expect(isValidLibyaPhone(''), isFalse);
    });

    test('the +218 form is never truncated', () {
      final normalized = normalizeLibyaPhone('+218912345678');
      expect(normalized, hasLength(13));
      expect(normalized, startsWith('+2189'));
    });
  });
}
