import 'dart:math';
import 'models.dart';

enum ShiftType { day, night, rest }

class RotationService {
  static ShiftType shiftForDate(DateTime date, DateTime anchorDate, int anchorOffset) {
    final d = DateTime(date.year, date.month, date.day);
    final a = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
    final diff = d.difference(a).inDays;
    final slot = ((diff + anchorOffset) % 6 + 6) % 6;

    if (slot == 0 || slot == 1) return ShiftType.day;
    if (slot == 2 || slot == 3) return ShiftType.night;
    return ShiftType.rest;
  }

  static List<DateTime> nightShiftDaysInMonth({
    required int year,
    required int month,
    required DateTime anchorDate,
    required int anchorOffset,
  }) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final result = <DateTime>[];
    for (int day = 1; day <= daysInMonth; day++) {
      final dt = DateTime(year, month, day);
      if (shiftForDate(dt, anchorDate, anchorOffset) == ShiftType.night) {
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

  static String randomOrderNumber(Random rnd) {
    return (35000000 + rnd.nextInt(999999)).toString();
  }

  static List<GeneratedShiftInvoice> distributeMonthlyBudget({
    required List<DateTime> nightDays,
    required double monthlyTotalBudget,
    required double deliveryFee,
    required List<MenuItem> menu,
    required bool includeDeliveryInBudget,
    int maxDistinctItemsPerInvoice = 6,
  }) {
    final activeMenu = menu.where((m) => m.enabledForDistribution && m.price > 0).toList();
    if (nightDays.isEmpty || activeMenu.isEmpty) return [];

    final rnd = Random(DateTime.now().millisecondsSinceEpoch);
    final n = nightDays.length;

    final targetItemsTotal = includeDeliveryInBudget
        ? max(0.0, monthlyTotalBudget - (deliveryFee * n))
        : monthlyTotalBudget;

    final base = (targetItemsTotal / n).floor();
    var remainder = (targetItemsTotal - (base * n)).round();

    final dayTargets = List<int>.generate(n, (_) => base);
    for (int i = 0; i < n && remainder > 0; i++) {
      dayTargets[i] += 1;
      remainder--;
    }

    final invoices = <GeneratedShiftInvoice>[];
    for (int i = 0; i < n; i++) {
      final target = dayTargets[i];
      final lines = _buildLinesForTarget(target, activeMenu, rnd, maxDistinctItemsPerInvoice);
      invoices.add(
        GeneratedShiftInvoice(
          date: nightDays[i],
          orderNumber: randomOrderNumber(rnd),
          timeText: randomNightTime(rnd),
          deliveryFee: deliveryFee,
          lines: lines,
        ),
      );
    }
    return invoices;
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
      final candidates = menu.where((m) => max(1, m.price.round()) <= diff).toList();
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
