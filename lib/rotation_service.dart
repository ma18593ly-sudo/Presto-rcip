/// Rotation 2/2/2 (two days, two nights, two rest) + monthly budget
/// distribution into realistic shift invoices. Rewritten clean.

import 'dart:math';

import 'models.dart';

enum ShiftType { day, night, rest }

enum RestaurantRotationMode { sequential, balancedRandom }

/// كم صنفاً مختلفاً في الفاتورة: رقم ثابت من 1 إلى 10، أو متوازن 4-6.
enum ItemCountMode { fixed, balanced }

/// كيف تُحسب ميزانية الأصناف لكل فاتورة:
/// - [periodTotal]: المبلغ الإجمالي يُقسم على كل ليالي الفترة (الشهر أو جزء منه).
/// - [perInvoice]: قيمة ثابتة لكل فاتورة/ليلة (العهدة: مثلاً 70 لكل ليلة).
/// - [perPerson]: قيمة للفرد الواحد × عدد الأفراد = قيمة الليلة الواحدة
///   (مثلاً عهدة 70 مقسمة على 4 أفراد = 17.5 للفرد، أو العكس: 17.5×4=70).
enum BudgetMode { periodTotal, perInvoice, perPerson }

/// الفرق الثلاثة في الروتيشن: كل فريق يبدأ من خانة مختلفة في الدورة
/// 2 نهار / 2 ليل / 2 راحة، فيتبدلون بحرية (نهار، ليل، راحة...).
enum RotationTeam { first, second, third }

extension RotationTeamInfo on RotationTeam {
  String get label {
    switch (this) {
      case RotationTeam.first:
        return 'الفريق الأول';
      case RotationTeam.second:
        return 'الفريق الثاني';
      case RotationTeam.third:
        return 'الفريق الثالث';
    }
  }

  /// الخانة المرجعية لكل فريق: الأول نهار 1، الثاني ليل 1، الثالث راحة 1.
  int get anchorSlot {
    switch (this) {
      case RotationTeam.first:
        return 0;
      case RotationTeam.second:
        return 2;
      case RotationTeam.third:
        return 4;
    }
  }

  String get hint {
    switch (this) {
      case RotationTeam.first:
        return 'يبدأ نهاراً';
      case RotationTeam.second:
        return 'يبدأ ليلاً';
      case RotationTeam.third:
        return 'يبدأ راحةً';
    }
  }
}

class RotationService {
  RotationService._();

  /// مرجع افتراضي: 1 ديسمبر 2026 يقع في الخانة 0 (نهار 1).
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

  static int _mod6(int value) => ((value % 6) + 6) % 6;

  static ShiftType shiftForSlot(int slot) {
    final s = _mod6(slot);
    if (s <= 1) return ShiftType.day;
    if (s <= 3) return ShiftType.night;
    return ShiftType.rest;
  }

  static int slotForDate(
    DateTime date, {
    DateTime? anchorDate,
    int? anchorSlot,
  }) {
    final a = anchorDate ?? defaultAnchorDate;
    final base = anchorSlot ?? defaultAnchorSlot;
    return _mod6(base + diffDays(date, a));
  }

  static ShiftType shiftForDate(
    DateTime date, {
    DateTime? anchorDate,
    int? anchorSlot,
  }) => shiftForSlot(
    slotForDate(date, anchorDate: anchorDate, anchorSlot: anchorSlot),
  );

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

  /// كل أيام الشهر التي تقع في وردية ليل (حتى [upToDate] إن وُجدت).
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

    for (var day = 1; day <= daysInMonth; day++) {
      final dt = DateTime(year, month, day);
      if (limit != null && dt.isAfter(limit)) break;
      if (shiftForDate(dt, anchorDate: anchorDate, anchorSlot: anchorSlot) ==
          ShiftType.night) {
        result.add(dt);
      }
    }
    return result;
  }

  /// كل أيام الليل بين [from] و[to] ضمناً (لفترة مخصصة قد لا تكون شهراً كاملاً،
  /// مثلاً من 1 إلى يوم 26 لأن الفواتير تُطلب أحياناً قبل نهاية الشهر).
  static List<DateTime> nightShiftDaysInRange({
    required DateTime from,
    required DateTime to,
    required DateTime anchorDate,
    required int anchorSlot,
  }) {
    final start = dateOnly(from);
    final end = dateOnly(to);
    if (end.isBefore(start)) return const [];
    final result = <DateTime>[];
    var cursor = start;
    // حدّ أمان: أقصى فترة عملية خمس سنوات تقريباً.
    var guard = 0;
    while (!cursor.isAfter(end) && guard++ < 2000) {
      if (shiftForDate(
            cursor,
            anchorDate: anchorDate,
            anchorSlot: anchorSlot,
          ) ==
          ShiftType.night) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  static String randomNightTime(Random rnd) {
    const hours = [20, 21, 22, 23, 0, 1, 2];
    final h = hours[rnd.nextInt(hours.length)];
    final m = rnd.nextInt(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String randomDayTime(Random rnd) {
    const hours = [9, 10, 11, 12, 13, 14, 15, 16, 17, 18];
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

  /// يوزّع الميزانية على أيام الليل: فاتورة لكل يوم ليل.
  /// [budgetMode] يحدد معنى [budgetAmount] و[personsCount]:
  /// - periodTotal: [budgetAmount] إجمالي الفترة، يُقسم على الليالي.
  /// - perInvoice: [budgetAmount] قيمة الليلة/الفاتورة الواحدة ثابتة.
  /// - perPerson: قيمة الليلة = [budgetAmount] (للفرد) × [personsCount].
  static List<GeneratedShiftInvoice> distributeMonthlyBudget({
    required List<DateTime> nightDays,
    required double budgetAmount,
    required double deliveryFee,
    required List<RestaurantProfile> restaurants,
    required RestaurantRotationMode rotationMode,
    required bool includeDeliveryInBudget,
    required int maxDistinctItemsPerInvoice,
    ItemCountMode itemCountMode = ItemCountMode.fixed,
    BudgetMode budgetMode = BudgetMode.periodTotal,
    int personsCount = 1,
    int seed = 202612,
  }) {
    final validRestaurants = restaurants
        .where((r) => r.menu.isNotEmpty)
        .toList();
    if (nightDays.isEmpty || validRestaurants.isEmpty) {
      return const [];
    }

    final rnd = Random(seed + nightDays.length * 97);
    final count = nightDays.length;
    final people = personsCount.clamp(1, 100);

    // ميزانية أصناف الليلة الواحدة حسب الوضع المختار.
    final double perNightItemsBudget;
    switch (budgetMode) {
      case BudgetMode.periodTotal:
        final totalDelivery = deliveryFee * count;
        final itemsTotal = includeDeliveryInBudget
            ? max(0.0, budgetAmount - totalDelivery)
            : max(0.0, budgetAmount);
        perNightItemsBudget = itemsTotal / count;
        break;
      case BudgetMode.perInvoice:
        perNightItemsBudget = includeDeliveryInBudget
            ? max(0.0, budgetAmount - deliveryFee)
            : max(0.0, budgetAmount);
        break;
      case BudgetMode.perPerson:
        final nightTotal = budgetAmount * people;
        perNightItemsBudget = includeDeliveryInBudget
            ? max(0.0, nightTotal - deliveryFee)
            : max(0.0, nightTotal);
        break;
    }

    final invoices = <GeneratedShiftInvoice>[];
    for (var i = 0; i < count; i++) {
      final picked = rotationMode == RestaurantRotationMode.sequential
          ? validRestaurants[i % validRestaurants.length]
          : validRestaurants[rnd.nextInt(validRestaurants.length)];

      final sourceMenu = _sourceMenu(picked);
      // تفاوت طبيعي بين الليالي لكنه لا يتجاوز قيمة الليلة أبداً:
      // الهدف بين 88% و100% من ميزانية الليلة.
      final jitter = (rnd.nextDouble() * 0.12) - 0.12; // -12% .. 0%
      final targetBudget = max(0, (perNightItemsBudget * (1 + jitter)).round());

      invoices.add(
        GeneratedShiftInvoice(
          date: dateOnly(nightDays[i]),
          orderNumber: randomOrderNumber(rnd),
          timeText: randomNightTime(rnd),
          deliveryFee: deliveryFee,
          lines: _buildLinesForTarget(
            targetBudget,
            sourceMenu,
            rnd,
            itemCountMode == ItemCountMode.balanced
                ? 4 +
                      rnd.nextInt(3) // متوازن: 4 أو 5 أو 6
                : maxDistinctItemsPerInvoice.clamp(1, 10),
          ),
          restaurant: picked,
        ),
      );
    }
    return invoices;
  }

  /// فاتورة استثنائية واحدة (نهار أو ليل) لميزانية أصناف محددة.
  static GeneratedShiftInvoice buildExtraInvoice({
    required DateTime date,
    required double targetItemsBudget,
    required double deliveryFee,
    required RestaurantProfile restaurant,
    required bool isDayShift,
    int maxDistinctItems = 5,
    String? note,
  }) {
    final rnd = Random(DateTime.now().microsecondsSinceEpoch);

    return GeneratedShiftInvoice(
      date: dateOnly(date),
      orderNumber: randomOrderNumber(rnd),
      timeText: isDayShift ? randomDayTime(rnd) : randomNightTime(rnd),
      deliveryFee: deliveryFee,
      lines: _buildLinesForTarget(
        max(0, targetItemsBudget.round()),
        _sourceMenu(restaurant),
        rnd,
        maxDistinctItems,
      ),
      restaurant: restaurant,
      isExtra: true,
      note: note ?? (isDayShift ? 'استثنائي - نهار' : 'استثنائي - ليل'),
    );
  }

  static List<MenuItem> _sourceMenu(RestaurantProfile restaurant) {
    final active = restaurant.menu
        .where((m) => m.enabledForDistribution && m.price > 0)
        .toList();
    return active.isNotEmpty ? active : restaurant.menu;
  }

  /// يبني سطور الفاتورة ليقترب مجموعها من [target] دون تجاوزه.
  static List<InvoiceLine> _buildLinesForTarget(
    int target,
    List<MenuItem> menu,
    Random rnd,
    int maxDistinct,
  ) {
    if (menu.isEmpty || target <= 0) return const [];

    final counts = <String, int>{};
    var current = 0;

    final pool = (List<MenuItem>.from(
      menu,
    )..shuffle(rnd)).take(min(maxDistinct, menu.length)).toList();

    for (final item in pool) {
      final priceInt = max(1, item.price.round());
      if (current + priceInt <= target) {
        counts[item.name] = (counts[item.name] ?? 0) + 1;
        current += priceInt;
      }
    }

    var guard = 0;
    while (current < target && guard < 300) {
      guard++;
      final remaining = target - current;
      // الملء يزيد كميات الأصناف المختارة فقط، ولا يضيف صنفاً مختلفاً
      // جديداً بعد بلوغ الحد الأقصى (1..10 أو متوازن 4..6).
      final candidates = menu.where((m) {
        if (max(1, m.price.round()) > remaining) return false;
        if (counts.containsKey(m.name)) return true;
        return counts.length < maxDistinct;
      }).toList();
      if (candidates.isEmpty) break;
      final pick = candidates[rnd.nextInt(candidates.length)];
      counts[pick.name] = (counts[pick.name] ?? 0) + 1;
      current += max(1, pick.price.round());
    }

    return [
      for (final entry in counts.entries)
        InvoiceLine(
          name: entry.key,
          price: menu.firstWhere((m) => m.name == entry.key).price,
          quantity: entry.value,
        ),
    ];
  }
}
