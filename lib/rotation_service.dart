import 'dart:math';
import 'models.dart';

enum ShiftType { day, night, rest }

enum RestaurantRotationMode { sequential, balancedRandom }

class RotationService {
  static final DateTime defaultAnchorDate = DateTime(2026, 12, 1);
  static const int defaultAnchorSlot = 0;

  static const List<String> slotLabels = [
    'نهار 1',
    'نهار 2',
    'ليل 1',
    'ليل 2',
    'راحة 1',
    'راحة 2',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int diffDays(DateTime date, DateTime anchor) {
    final d = dateOnly(date);
    final a = dateOnly(anchor);
    return (d.millisecondsSinceEpoch - a.millisecondsSinceEpoch) ~/
        Duration.millisecondsPerDay;
  }

  static ShiftType shiftForSlot(int slot) {
    final s = ((slot % 6) + 6) % 6;
    if (s == 0 || s == 1) return ShiftType.day;
    if (s == 2 || s == 3) return ShiftType.night;
    return ShiftType.rest;
  }

  static ShiftType shiftForDate(
    DateTime date, {
    DateTime? anchorDate,
    int? anchorSlot,
  }) {
    final a = anchorDate ?? defaultAnchorDate;
    final base = anchorSlot ?? defaultAnchorSlot;
    final slot = ((base + diffDays(date, a)) % 6 + 6) % 6;
    return shiftForSlot(slot);
  }

  static String shiftLabel(ShiftType type) {
    switch (type) {
      case ShiftType.day:
        return 'نهار';
      case ShiftType.night:
        return 'ليل';
      case ShiftType.rest:
        return 'راحة';
    }
  }

  static List<DateTime> nightShiftDaysInMonth({
    required int year,
    required int month,
    required DateTime anchorDate,
    required int anchorSlot,
    DateTime? upToDate,
  }) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final limit = upToDate == null ? null : dateOnly(upToDate);
    final result = <DateTime>[];

    for (int day = 1; day <= daysInMonth; day++) {
      final dt = DateTime(year, month, day);
      if (limit != null && dt.isAfter(limit)) break;

      if (shiftForDate(dt, anchorDate: anchorDate, anchorSlot: anchorSlot) ==
          ShiftType.night) {
        result.add(dt);
      }
    }
    return result;
  }

  static String randomNightTime(Random rnd) {
    final hours = [20, 21, 22, 23, 0, 1, 2];
    final h = hours[rnd.nextInt(hours.length)];
    final m = rnd.nextInt(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String randomDayTime(Random rnd) {
    final hours = [9, 10, 11, 12, 13, 14, 15, 16, 17, 18];
    final h = hours[rnd.nextInt(hours.length)];
    final m = rnd.nextInt(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String randomOrderNumber(Random rnd) {
    final digits = 6 + rnd.nextInt(3);
    final minVal = pow(10, digits - 1).toInt();
    final span = pow(10, digits).toInt() - minVal;
    return (minVal + rnd.nextInt(span)).toString();
  }

  static List<GeneratedShiftInvoice> distributeMonthlyBudget({
    required List<DateTime> nightDays,
    required double monthlyTotalBudget,
    required double deliveryFee,
    required List<RestaurantProfile> restaurants,
    required RestaurantRotationMode rotationMode,
    required bool includeDeliveryInBudget,
    required int maxDistinctItemsPerInvoice,
    int seed = 202612,
  }) {
    final validRestaurants =
        restaurants.where((r) => r.menu.isNotEmpty).toList();
    if (nightDays.isEmpty || validRestaurants.isEmpty) {
      return <GeneratedShiftInvoice>[];
    }

    final rnd = Random(seed + nightDays.length * 97);
    final count = nightDays.length;
    final totalDelivery = deliveryFee * count;

    final itemsBudgetTotal = includeDeliveryInBudget
        ? max(0.0, monthlyTotalBudget - totalDelivery)
        : max(0.0, monthlyTotalBudget);

    final baseBudget = itemsBudgetTotal / count;
    final invoices = <GeneratedShiftInvoice>[];

    for (int i = 0; i < count; i++) {
      final picked = rotationMode == RestaurantRotationMode.sequential
          ? validRestaurants[i % validRestaurants.length]
          : validRestaurants[rnd.nextInt(validRestaurants.length)];

      final activeMenu = picked.menu
          .where((m) => m.enabledForDistribution && m.price > 0)
          .toList();
      final sourceMenu = activeMenu.isNotEmpty ? activeMenu : picked.menu;

      final jitter = (rnd.nextDouble() * 0.24) - 0.12;
      final targetBudget = max(0, (baseBudget * (1 + jitter)).round());

      final lines = sourceMenu.isEmpty
          ? <InvoiceLine>[]
          : _buildLinesForTarget(
              targetBudget,
              sourceMenu,
              rnd,
              maxDistinctItemsPerInvoice.clamp(1, 8),
            );

      invoices.add(
        GeneratedShiftInvoice(
          date: dateOnly(nightDays[i]),
          orderNumber: randomOrderNumber(rnd),
          timeText: randomNightTime(rnd),
          deliveryFee: deliveryFee,
          lines: lines,
          restaurant: picked,
        ),
      );
    }

    return invoices;
  }

  static GeneratedShiftInvoice buildExtraInvoice({
    required DateTime date,
    required double targetItemsBudget,
    required double deliveryFee,
    required RestaurantProfile restaurant,
    required bool isDayShift,
    int maxDistinctItems = 5,
    String? note,
  }) {
    final activeMenu = restaurant.menu
        .where((m) => m.enabledForDistribution && m.price > 0)
        .toList();
    final sourceMenu = activeMenu.isNotEmpty ? activeMenu : restaurant.menu;
    final rnd = Random(DateTime.now().microsecondsSinceEpoch);

    final lines = sourceMenu.isEmpty
        ? <InvoiceLine>[]
        : _buildLinesForTarget(
            max(0, targetItemsBudget.round()),
            sourceMenu,
            rnd,
            maxDistinctItems,
          );

    return GeneratedShiftInvoice(
      date: dateOnly(date),
      orderNumber: randomOrderNumber(rnd),
      timeText: isDayShift ? randomDayTime(rnd) : randomNightTime(rnd),
      deliveryFee: deliveryFee,
      lines: lines,
      restaurant: restaurant,
      isExtra: true,
      note: note ?? (isDayShift ? 'استثنائي - نهار' : 'استثنائي - ليل'),
    );
  }

  static List<InvoiceLine> _buildLinesForTarget(
    int target,
    List<MenuItem> menu,
    Random rnd,
    int maxDistinct,
  ) {
    final counts = <String, int>{};
    int current = 0;

    final shuffled = List<MenuItem>.from(menu)..shuffle(rnd);
    final pool = shuffled.take(min(maxDistinct, shuffled.length)).toList();

    for (final item in pool) {
      final priceInt = max(1, item.price.round());
      if (current + priceInt <= target) {
        counts[item.name] = (counts[item.name] ?? 0) + 1;
        current += priceInt;
      }
    }

    int guard = 0;
    while (current < target && guard < 300) {
      guard++;
      final diff = target - current;
      final candidates =
          menu.where((m) => max(1, m.price.round()) <= diff).toList();
      if (candidates.isEmpty) break;
      final pick = candidates[rnd.nextInt(candidates.length)];
      counts[pick.name] = (counts[pick.name] ?? 0) + 1;
      current += max(1, pick.price.round());
    }

    final lines = <InvoiceLine>[];
    for (final entry in counts.entries) {
      final m = menu.firstWhere((item) => item.name == entry.key);
      lines.add(InvoiceLine(name: m.name, price: m.price, quantity: entry.value));
    }
    return lines;
  }
}
