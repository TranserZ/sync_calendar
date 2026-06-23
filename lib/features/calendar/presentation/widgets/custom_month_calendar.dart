import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../../data/models/event_model.dart';
import '../../../../data/models/category_model.dart';
import '../providers/calendar_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../utils/recurrence.dart';

const int _kMaxLanes = 3;
const int _kInitialPage = 1200;

class CustomMonthCalendar extends ConsumerStatefulWidget {
  final void Function(DateTime date) onDayTap;
  final void Function(DateTime date) onDayLongPress;
  final void Function(DateTime month)? onMonthChanged;

  const CustomMonthCalendar({
    super.key,
    required this.onDayTap,
    required this.onDayLongPress,
    this.onMonthChanged,
  });

  @override
  ConsumerState<CustomMonthCalendar> createState() =>
      _CustomMonthCalendarState();
}

class _CustomMonthCalendarState extends ConsumerState<CustomMonthCalendar> {
  late DateTime _focusedMonth;
  late PageController _pageCtrl;

  final Map<int, Map<DateTime, String>> _holidayCache = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _pageCtrl = PageController(initialPage: _kInitialPage);
    _fetchHolidays(now.year);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  DateTime _pageToMonth(int page) {
    final diff = page - _kInitialPage;
    final now = DateTime.now();
    return DateTime(now.year, now.month + diff);
  }

  Future<void> _fetchHolidays(int year) async {
    if (_holidayCache.containsKey(year)) return;
    try {
      final res = await http
          .get(Uri.parse(
              'https://date.nager.at/api/v3/PublicHolidays/$year/KR'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        final map = <DateTime, String>{};
        for (final item in list) {
          final parts = (item['date'] as String).split('-');
          final dt = DateTime(
              int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          map[dt] = item['localName'] as String? ??
              item['name'] as String? ??
              '';
        }
        if (mounted) setState(() => _holidayCache[year] = map);
      }
    } catch (_) {}
  }

  Map<DateTime, String> _holidaysForMonth(DateTime month) {
    final result = <DateTime, String>{};
    result.addAll(_holidayCache[month.year] ?? {});
    result.addAll(_holidayCache[month.year + 1] ?? {});
    return result;
  }

  Widget _buildMonthGrid(
    int page,
    List<EventModel> allEvents,
    List<CategoryModel> categories,
    DateTime selectedDate,
    DateTime today,
  ) {
    final month = _pageToMonth(page);

    final firstOfMonth = DateTime(month.year, month.month, 1);
    final startOffset = firstOfMonth.weekday % 7;
    final gridStart = firstOfMonth.subtract(Duration(days: startOffset));

    final weeks = <DateTime>[];
    DateTime ws = gridStart;
    final monthEnd = DateTime(month.year, month.month + 1, 0);
    while (!ws.isAfter(monthEnd)) {
      weeks.add(ws);
      ws = ws.add(const Duration(days: 7));
    }

    final gridEnd = gridStart.add(Duration(days: 7 * weeks.length));
    final expandedEvents = <EventModel>[];
    for (final e in allEvents) {
      expandedEvents.addAll(expandForRange(e, gridStart, gridEnd));
    }

    _fetchHolidays(month.year + 1);
    final holidays = _holidaysForMonth(month);

    return Column(
      children: weeks
          .map((weekStart) => Expanded(
                child: _WeekRow(
                  weekStart: weekStart,
                  focusedMonth: month,
                  events: expandedEvents,
                  categories: categories,
                  selectedDate: selectedDate,
                  today: today,
                  holidays: holidays,
                  onDayTap: widget.onDayTap,
                  onDayLongPress: widget.onDayLongPress,
                ),
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventsStreamProvider).value ?? [];
    final categories = ref.watch(categoriesStreamProvider).value ?? [];
    final selectedDate = ref.watch(selectedDateProvider);
    final today = DateTime.now();

    return Column(
      children: [
        // ── 요일 헤더 ─────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 4, top: 2),
          child: Row(
            children: ['일', '월', '화', '수', '목', '금', '토']
                .asMap()
                .entries
                .map((e) {
              final color = e.key == 0
                  ? AppTheme.dustyPink
                  : e.key == 6
                      ? AppTheme.plumAccent
                      : Colors.grey[500]!;
              return Expanded(
                child: Text(
                  e.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // ── 월 그리드 (스와이프로 월 이동) ───────────────────
        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            onPageChanged: (page) {
              setState(() {
                _focusedMonth = _pageToMonth(page);
                _fetchHolidays(_focusedMonth.year);
              });
              widget.onMonthChanged?.call(_focusedMonth);
            },
            itemBuilder: (context, page) => _buildMonthGrid(
              page,
              events,
              categories,
              selectedDate,
              today,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Week Row ──────────────────────────────────────────────────────────────

class _WeekRow extends StatelessWidget {
  final DateTime weekStart;
  final DateTime focusedMonth;
  final List<EventModel> events;
  final List<CategoryModel> categories;
  final DateTime selectedDate;
  final DateTime today;
  final Map<DateTime, String> holidays;
  final void Function(DateTime) onDayTap;
  final void Function(DateTime) onDayLongPress;

  const _WeekRow({
    required this.weekStart,
    required this.focusedMonth,
    required this.events,
    required this.categories,
    required this.selectedDate,
    required this.today,
    required this.holidays,
    required this.onDayTap,
    required this.onDayLongPress,
  });

  static DateTime _d(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _startCol(EventModel e) {
    final s = _d(e.start);
    if (s.isBefore(weekStart)) return 0;
    return s.difference(weekStart).inDays.clamp(0, 6);
  }

  int _endCol(EventModel e) {
    final end = _d(e.end);
    final weekEnd = weekStart.add(const Duration(days: 6));
    if (end.isAfter(weekEnd)) return 6;
    return end.difference(weekStart).inDays.clamp(0, 6);
  }

  bool _overlapsWeek(EventModel e) {
    final weekEnd = weekStart.add(const Duration(days: 6));
    return !_d(e.start).isAfter(weekEnd) && !_d(e.end).isBefore(weekStart);
  }

  @override
  Widget build(BuildContext context) {
    final weekEvents = events.where(_overlapsWeek).toList();

    weekEvents.sort((a, b) {
      final aD = _d(a.end).difference(_d(a.start)).inDays;
      final bD = _d(b.end).difference(_d(b.start)).inDays;
      if (bD != aD) return bD.compareTo(aD);
      return a.start.compareTo(b.start);
    });

    final eventLane = <String, int>{};
    final laneColUsed = <int, Set<int>>{};

    for (final e in weekEvents) {
      final sc = _startCol(e);
      final ec = _endCol(e);
      if (sc > ec) continue;
      final cols = {for (int c = sc; c <= ec; c++) c};

      int lane = 0;
      while (lane < _kMaxLanes) {
        if (cols.intersection(laneColUsed[lane] ?? {}).isEmpty) break;
        lane++;
      }
      if (lane >= _kMaxLanes) continue;

      eventLane[e.id] = lane;
      laneColUsed[lane] = (laneColUsed[lane] ?? {})..addAll(cols);
    }

    int todayCol = -1;
    int selectedCol = -1;
    for (int i = 0; i < 7; i++) {
      final d = weekStart.add(Duration(days: i));
      if (_sameDay(d, today)) todayCol = i;
      if (_sameDay(d, selectedDate)) selectedCol = i;
    }

    return LayoutBuilder(builder: (context, constraints) {
      final totalW = constraints.maxWidth;
      final totalH = constraints.maxHeight;
      final cellW = totalW / 7;

      const laneGap = 1.0;
      final dateAreaH = (totalH * 0.38).clamp(22.0, 28.0);
      final availH = totalH - dateAreaH;
      final laneH = ((availH - (_kMaxLanes - 1) * laneGap) / _kMaxLanes)
          .clamp(8.0, 22.0);

      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // ── 선택 날짜 열 배경 ─────────────────────────────
          if (selectedCol >= 0 && selectedCol != todayCol)
            Positioned(
              left: selectedCol * cellW,
              top: 0,
              width: cellW,
              height: totalH,
              child: Container(color: Colors.grey.withValues(alpha: 0.10)),
            ),

          // ── 오늘 열 배경 (매우 연한 초코 틴트) ──────────
          if (todayCol >= 0)
            Positioned(
              left: todayCol * cellW,
              top: 0,
              width: cellW,
              height: totalH,
              child: Container(
                color: AppTheme.chocolateDark.withValues(alpha: 0.05),
              ),
            ),

          // ── 상단 테두리 ───────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(height: 0.5, color: const Color(0xFFEDD9D0)),
          ),

          // ── 세로 구분선 ───────────────────────────────────
          ...List.generate(
            7,
            (i) => Positioned(
              top: 0, bottom: 0, left: i * cellW,
              child: Container(width: 0.5, color: const Color(0xFFF0E8E0)),
            ),
          ),

          // ── 날짜 탭 영역 + 날짜 숫자 ─────────────────────
          Row(
            children: List.generate(7, (i) {
              final day = weekStart.add(Duration(days: i));
              final inMonth = day.month == focusedMonth.month;
              final isToday = _sameDay(day, today);
              final holiday = holidays[DateTime(day.year, day.month, day.day)];
              final isHoliday = holiday != null && holiday.isNotEmpty;
              final isSun = i == 0;
              final isSat = i == 6;

              Color numColor;
              if (!inMonth) {
                numColor = const Color(0xFFCEC5BE);
              } else if (isSun || isHoliday) {
                numColor = AppTheme.dustyPink;
              } else if (isSat) {
                numColor = AppTheme.plumAccent;
              } else {
                numColor = AppTheme.chocolateDark.withValues(alpha: 0.85);
              }

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => onDayTap(day),
                  onLongPress: () => onDayLongPress(day),
                  child: SizedBox(
                    height: totalH,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 3),
                        // 오늘: 초코 원형 배경 + 흰 텍스트
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: isToday
                              ? const BoxDecoration(
                                  color: AppTheme.chocolateDark,
                                  shape: BoxShape.circle,
                                )
                              : null,
                          child: Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                              color: isToday ? Colors.white : numColor,
                            ),
                          ),
                        ),
                        // 공휴일 이름
                        if (isHoliday && dateAreaH >= 26.0)
                          SizedBox(
                            width: cellW - 2,
                            child: Text(
                              holiday,
                              style: const TextStyle(
                                fontSize: 7,
                                color: AppTheme.dustyPink,
                                height: 1.1,
                              ),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),

          // ── 이벤트 바 ─────────────────────────────────────
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                children: weekEvents
                    .where((e) => eventLane.containsKey(e.id))
                    .map((e) {
                  final lane = eventLane[e.id]!;
                  final sc = _startCol(e);
                  final ec = _endCol(e);
                  final weekEnd = weekStart.add(const Duration(days: 6));
                  final startsHere = !_d(e.start).isBefore(weekStart);
                  final endsHere = !_d(e.end).isAfter(weekEnd);

                  final cat = categories
                      .cast<CategoryModel?>()
                      .firstWhere((c) => c?.id == e.categoryId,
                          orElse: () => null);
                  final color = Color(cat?.colorValue ?? e.colorValue);

                  const edgeGap = 2.0;
                  final left = sc * cellW + (startsHere ? edgeGap : 0);
                  final width = (ec - sc + 1) * cellW -
                      (startsHere ? edgeGap : 0) -
                      (endsHere ? edgeGap : 0);
                  final top = dateAreaH + lane * (laneH + laneGap);

                  return Positioned(
                    left: left,
                    top: top,
                    width: width,
                    height: laneH - 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.horizontal(
                          left: startsHere
                              ? const Radius.circular(5)
                              : Radius.zero,
                          right: endsHere
                              ? const Radius.circular(5)
                              : Radius.zero,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.centerLeft,
                      child: startsHere
                          ? Text(
                              e.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                height: 1.1,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      );
    });
  }
}
