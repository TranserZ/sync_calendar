import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _displayFormat = DateFormat('M월 d일 (E)', 'ko');
  static final DateFormat _fullDisplayFormat = DateFormat('yyyy년 M월 d일', 'ko');

  static String formatDate(DateTime dt) => _dateFormat.format(dt);
  static String formatTime(DateTime dt) => _timeFormat.format(dt);
  static String displayDate(DateTime dt) => _displayFormat.format(dt);
  static String displayFullDate(DateTime dt) => _fullDisplayFormat.format(dt);

  /// 슬롯 인덱스 → DateTime 변환
  static DateTime slotIndexToDateTime(
    DateTime rangeStart,
    int dayStartHour,
    int slotMinutes,
    int index, {
    int dayEndHour = 24,
  }) {
    final slotsPerDay = ((dayEndHour - dayStartHour) * 60) ~/ slotMinutes;
    final dayOffset = index ~/ slotsPerDay;
    final slotInDay = index % slotsPerDay;
    final minuteOffset = slotInDay * slotMinutes;
    return DateTime(
      rangeStart.year,
      rangeStart.month,
      rangeStart.day + dayOffset,
      dayStartHour + minuteOffset ~/ 60,
      minuteOffset % 60,
    );
  }

  /// 총 슬롯 수 계산
  static int totalSlots(
    DateTime dateStart,
    DateTime dateEnd,
    int dayStartHour,
    int dayEndHour,
    int slotMinutes,
  ) {
    final days = dateEnd.difference(dateStart).inDays + 1;
    final minutesPerDay = (dayEndHour - dayStartHour) * 60;
    final slotsPerDay = minutesPerDay ~/ slotMinutes;
    return days * slotsPerDay;
  }

  /// DateTime → 슬롯 인덱스 (범위 밖이면 -1)
  static int dateTimeToSlotIndex(
    DateTime dt,
    DateTime rangeStart,
    int dayStartHour,
    int dayEndHour,
    int slotMinutes,
  ) {
    final slotsPerDay = ((dayEndHour - dayStartHour) * 60) ~/ slotMinutes;
    final dayOffset = dt.difference(DateTime(rangeStart.year, rangeStart.month, rangeStart.day)).inDays;
    if (dayOffset < 0) return -1;
    final minuteInDay = dt.hour * 60 + dt.minute - dayStartHour * 60;
    if (minuteInDay < 0 || minuteInDay >= (dayEndHour - dayStartHour) * 60) return -1;
    final slotInDay = minuteInDay ~/ slotMinutes;
    return dayOffset * slotsPerDay + slotInDay;
  }
}
