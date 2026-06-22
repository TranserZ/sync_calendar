import 'package:flutter/material.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';

const double _kCellW = 46;
const double _kCellH = 30;
const double _kLabelW = 54;

class AvailabilityHeatmap extends StatelessWidget {
  final RoomModel room;
  final RoomResult result;
  final List<RoomAvailability> availabilities;
  final List<RoomMember> members;

  const AvailabilityHeatmap({
    super.key,
    required this.room,
    required this.result,
    required this.availabilities,
    required this.members,
  });

  void _onCellTap(BuildContext context, int idx) {
    final dt = AppDateUtils.slotIndexToDateTime(
      room.dateStart,
      room.dayStartHour,
      room.slotMinutes,
      idx,
      dayEndHour: room.dayEndHour,
    );
    final endDt = dt.add(Duration(minutes: room.slotMinutes));

    final availableUids = availabilities
        .where((a) => idx < a.slots.length && a.slots[idx])
        .map((a) => a.uid)
        .toSet();
    final availableMembers =
        members.where((m) => availableUids.contains(m.uid)).toList();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _SlotMembersSheet(
        startTime: dt,
        endTime: endDt,
        members: availableMembers,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    final slotsPerDay =
        ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;
    final maxCount = result.countPerSlot.isEmpty
        ? 1
        : result.countPerSlot.reduce((a, b) => a > b ? a : b);
    const weekdays = ['일', '월', '화', '수', '목', '금', '토'];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 제목 + 범례
          Row(
            children: [
              const Text('가능 시간 히트맵',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              _Legend(maxCount: maxCount),
            ],
          ),
          const SizedBox(height: 12),

          // Best 배너
          if (result.bestSlots.isNotEmpty)
            _BestSlotBanner(room: room, result: result),

          const SizedBox(height: 12),

          // 그리드
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 날짜 헤더
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SizedBox(width: _kLabelW),
                    ...List.generate(days, (d) {
                      final date = room.dateStart.add(Duration(days: d));
                      final wd = weekdays[date.weekday % 7];
                      final isWeekend = date.weekday == DateTime.saturday ||
                          date.weekday == DateTime.sunday;
                      return SizedBox(
                        width: _kCellW + 2,
                        child: Column(
                          children: [
                            Text(
                              '${date.month}/${date.day}',
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              wd,
                              style: TextStyle(
                                fontSize: 9,
                                color: isWeekend ? Colors.red : Colors.grey,
                                fontWeight: isWeekend
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 4),

                // 시간 행 × 날짜 열
                ...List.generate(slotsPerDay, (s) {
                  final minuteOffset =
                      room.dayStartHour * 60 + s * room.slotMinutes;
                  final hour = minuteOffset ~/ 60;
                  final minute = minuteOffset % 60;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: _kLabelW,
                        height: _kCellH + 2,
                        child: minute == 0
                            ? Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Text(
                                    '${hour.toString().padLeft(2, '0')}:00',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      ...List.generate(days, (d) {
                        final idx = d * slotsPerDay + s;
                        final count = idx < result.countPerSlot.length
                            ? result.countPerSlot[idx]
                            : 0;
                        final isBest = result.bestSlots.contains(idx);
                        return _HeatCell(
                          count: count,
                          maxCount: maxCount,
                          isBest: isBest,
                          onTap: count > 0
                              ? () => _onCellTap(context, idx)
                              : null,
                        );
                      }),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Heat Cell ─────────────────────────────────────────────────

class _HeatCell extends StatelessWidget {
  final int count;
  final int maxCount;
  final bool isBest;
  final VoidCallback? onTap;

  const _HeatCell({
    required this.count,
    required this.maxCount,
    required this.isBest,
    this.onTap,
  });

  Color _cellColor() {
    if (count == 0) return const Color(0xFFEEEEEE);
    if (isBest) return const Color(0xFFFFD54F);
    final ratio = maxCount > 1 ? (count - 1) / (maxCount - 1) : 1.0;
    return Color.lerp(const Color(0xFFBBDEFB), AppTheme.primary, ratio)!;
  }

  @override
  Widget build(BuildContext context) {
    final color = _cellColor();
    final ratio = maxCount > 1 ? (count - 1) / (maxCount - 1) : 1.0;
    final textWhite = count > 0 && !isBest && ratio > 0.55;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: _kCellW,
        height: _kCellH,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
        child: count > 0
            ? Center(
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    color: textWhite ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

// ─── Legend ────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  final int maxCount;
  const _Legend({required this.maxCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('낮음', style: TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(width: 4),
        ...List.generate(5, (i) {
          final ratio = i / 4;
          return Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: Color.lerp(
                  const Color(0xFFBBDEFB), AppTheme.primary, ratio),
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
        const SizedBox(width: 4),
        Text('$maxCount명',
            style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(width: 8),
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD54F),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        const Text('Best',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.amber)),
      ],
    );
  }
}

// ─── Best Slot Banner ──────────────────────────────────────────

/// 연속된 best 슬롯을 시간 구간으로 병합 (최대 3개 반환)
List<String> _bestSlotRanges(RoomModel room, List<int> bestSlots) {
  if (bestSlots.isEmpty) return [];

  final sorted = [...bestSlots]..sort();
  final slotsPerDay =
      ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;

  DateTime todt(int idx) => AppDateUtils.slotIndexToDateTime(
        room.dateStart, room.dayStartHour, room.slotMinutes, idx,
        dayEndHour: room.dayEndHour,
      );

  String fmtEnd(DateTime dt) =>
      (dt.hour == 0 && dt.minute == 0) ? '24:00' : AppDateUtils.formatTime(dt);

  final ranges = <String>[];
  int rs = sorted[0];
  int re = sorted[0];

  void emit() {
    final startDt = todt(rs);
    final endDt = todt(re).add(Duration(minutes: room.slotMinutes));
    ranges.add(
      '${AppDateUtils.displayDate(startDt)} '
      '${AppDateUtils.formatTime(startDt)} ~ ${fmtEnd(endDt)}',
    );
  }

  for (int i = 1; i < sorted.length; i++) {
    final prev = sorted[i - 1];
    final curr = sorted[i];
    if (curr == prev + 1 && curr ~/ slotsPerDay == prev ~/ slotsPerDay) {
      re = curr;
    } else {
      emit();
      if (ranges.length >= 3) return ranges;
      rs = curr;
      re = curr;
    }
  }
  emit();

  return ranges.take(3).toList();
}

class _BestSlotBanner extends StatelessWidget {
  final RoomModel room;
  final RoomResult result;

  const _BestSlotBanner({required this.room, required this.result});

  @override
  Widget build(BuildContext context) {
    final bestTimes = _bestSlotRanges(room, result.bestSlots);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withAlpha(26),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.secondary.withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.star, color: AppTheme.secondary, size: 16),
              SizedBox(width: 4),
              Text(
                '가장 많이 겹치는 Best 시간',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.secondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...bestTimes.map((t) => Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('• $t', style: const TextStyle(fontSize: 13)),
              )),
        ],
      ),
    );
  }
}

// ─── Slot Members Sheet ────────────────────────────────────────

class _SlotMembersSheet extends StatelessWidget {
  final DateTime startTime;
  final DateTime endTime;
  final List<RoomMember> members;

  const _SlotMembersSheet({
    required this.startTime,
    required this.endTime,
    required this.members,
  });

  @override
  Widget build(BuildContext context) {
    final endStr = (endTime.hour == 0 && endTime.minute == 0)
        ? '24:00'
        : AppDateUtils.formatTime(endTime);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '${AppDateUtils.displayDate(startTime)}  '
              '${AppDateUtils.formatTime(startTime)} ~ $endStr',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              '${members.length}명 가능',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (members.isEmpty)
              Text('가능한 멤버가 없어요',
                  style: TextStyle(color: Colors.grey[500]))
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: members
                    .map((m) => Chip(
                          avatar: CircleAvatar(
                            backgroundImage: m.photoUrl != null
                                ? NetworkImage(m.photoUrl!)
                                : null,
                            child: m.photoUrl == null
                                ? const Icon(Icons.person, size: 14)
                                : null,
                          ),
                          label: Text(m.displayName,
                              style: const TextStyle(fontSize: 13)),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
