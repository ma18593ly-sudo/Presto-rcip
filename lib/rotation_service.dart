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
