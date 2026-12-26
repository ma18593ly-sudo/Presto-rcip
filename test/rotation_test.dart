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
        monthlyTotalBudget: 1000,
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
}
