import '../../../data/models/event_model.dart';

/// Expands [base] into all occurrences overlapping [rangeStart]..[rangeEnd].
List<EventModel> expandForRange(
  EventModel base,
  DateTime rangeStart,
  DateTime rangeEnd,
) {
  if (base.repeatType == 'none') return [base];

  final duration = base.end.difference(base.start);
  final instances = <EventModel>[];
  var cur = base.start;
  var idx = 0;

  while (true) {
    // Respect optional repeat end date
    if (base.repeatEndDate != null) {
      final repeatEnd = DateTime(
        base.repeatEndDate!.year,
        base.repeatEndDate!.month,
        base.repeatEndDate!.day,
        23, 59, 59,
      );
      if (cur.isAfter(repeatEnd)) break;
    }

    final instanceEnd = cur.add(duration);

    // Add if overlaps with requested range
    if (!instanceEnd.isBefore(rangeStart) && !cur.isAfter(rangeEnd)) {
      instances.add(base.copyWith(
        id: idx == 0 ? base.id : '${base.id}_r$idx',
        start: cur,
        end: instanceEnd,
      ));
    }

    // Stop once we've passed the range (don't keep generating forever)
    if (cur.isAfter(rangeEnd)) break;

    cur = _nextOccurrence(base, cur);
    idx++;
    if (idx > 1095) break; // ~3-year safety cap
  }

  return instances;
}

/// Whether [base] has an occurrence that includes [date] (for agenda panel).
bool occursOnDate(EventModel base, DateTime date) {
  if (base.repeatType == 'none') {
    return !base.start.isAfter(DateTime(date.year, date.month, date.day, 23, 59)) &&
        !base.end.isBefore(DateTime(date.year, date.month, date.day));
  }

  final dateOnly = DateTime(date.year, date.month, date.day);
  final baseOnly = DateTime(base.start.year, base.start.month, base.start.day);
  if (dateOnly.isBefore(baseOnly)) return false;

  if (base.repeatEndDate != null) {
    final endOnly = DateTime(
        base.repeatEndDate!.year, base.repeatEndDate!.month, base.repeatEndDate!.day);
    if (dateOnly.isAfter(endOnly)) return false;
  }

  // Duration in full days (for multi-day events, any day in the span counts)
  final durDays = DateTime(base.end.year, base.end.month, base.end.day)
      .difference(baseOnly)
      .inDays;

  // Check if a valid occurrence starts within [dateOnly - durDays, dateOnly]
  for (int offset = 0; offset <= durDays; offset++) {
    final candidate = dateOnly.subtract(Duration(days: offset));
    if (candidate.isBefore(baseOnly)) break;
    if (_startsOnDate(base, candidate, baseOnly)) return true;
  }
  return false;
}

bool _startsOnDate(EventModel base, DateTime date, DateTime baseOnly) {
  final d = DateTime(date.year, date.month, date.day);
  if (d.isBefore(baseOnly)) return false;
  switch (base.repeatType) {
    case 'daily':
      return true;
    case 'weekly':
      return d.difference(baseOnly).inDays % 7 == 0;
    case 'weekdays':
      return date.weekday != DateTime.saturday &&
          date.weekday != DateTime.sunday;
    case 'monthlyDate':
      return date.day == base.start.day;
    case 'monthlyWeekday':
      return date.weekday == base.start.weekday &&
          _weekdayN(date) == _weekdayN(base.start);
    case 'yearly':
      return date.month == base.start.month && date.day == base.start.day;
    default:
      return false;
  }
}

DateTime _nextOccurrence(EventModel base, DateTime cur) {
  switch (base.repeatType) {
    case 'daily':
      return cur.add(const Duration(days: 1));

    case 'weekly':
      return cur.add(const Duration(days: 7));

    case 'weekdays':
      var next = cur.add(const Duration(days: 1));
      while (next.weekday == DateTime.saturday ||
          next.weekday == DateTime.sunday) {
        next = next.add(const Duration(days: 1));
      }
      return next;

    case 'monthlyDate':
      final nextM = cur.month % 12 + 1;
      final nextY = cur.month == 12 ? cur.year + 1 : cur.year;
      // Last day of nextM (DateTime trick: day 0 of month+1 = last day of month)
      final maxDay = DateTime(nextY, nextM + 1, 0).day;
      return DateTime(nextY, nextM, cur.day.clamp(1, maxDay), cur.hour, cur.minute);

    case 'monthlyWeekday':
      final n = _weekdayN(base.start);
      final wd = base.start.weekday;
      final nextM = cur.month % 12 + 1;
      final nextY = cur.month == 12 ? cur.year + 1 : cur.year;
      return _nthWdOfMonth(DateTime(nextY, nextM), wd, n,
          hour: cur.hour, minute: cur.minute);

    case 'yearly':
      return DateTime(cur.year + 1, cur.month, cur.day, cur.hour, cur.minute);

    default:
      // Unknown repeat type: stop iteration
      return cur.add(const Duration(days: 365 * 100));
  }
}

int _weekdayN(DateTime d) => ((d.day - 1) ~/ 7) + 1;

DateTime _nthWdOfMonth(DateTime month, int wd, int n,
    {int hour = 0, int minute = 0}) {
  var d = DateTime(month.year, month.month, 1, hour, minute);
  while (d.weekday != wd) {
    d = d.add(const Duration(days: 1));
  }
  final result = d.add(Duration(days: 7 * (n - 1)));
  // If nth weekday overflows into next month, use last occurrence instead
  return result.month != month.month
      ? result.subtract(const Duration(days: 7))
      : result;
}
