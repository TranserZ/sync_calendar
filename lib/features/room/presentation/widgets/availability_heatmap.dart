import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';

const double _kCellW  = 46;
const double _kCellH  = 30;
const double _kLabelW = 54;

const List<String> _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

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
      room.dateStart, room.dayStartHour, room.slotMinutes, idx,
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
      backgroundColor: AppTheme.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SlotMembersSheet(
        startTime: dt,
        endTime: endDt,
        members: availableMembers,
      ),
    );
  }

  /// best slot에서 가능한 멤버 목록
  List<RoomMember> _bestMembers() {
    if (result.bestSlots.isEmpty) return [];
    final idx = result.bestSlots.first;
    final uids = availabilities
        .where((a) => idx < a.slots.length && a.slots[idx])
        .map((a) => a.uid)
        .toSet();
    return members.where((m) => uids.contains(m.uid)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    final slotsPerDay =
        ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;
    final maxCount = result.countPerSlot.isEmpty
        ? 1
        : result.countPerSlot.reduce((a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 제목 + 범례 ────────────────────────────────────
          Row(
            children: [
              const Text(
                '가능 시간 히트맵',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppTheme.chocolateDark,
                ),
              ),
              const Spacer(),
              _Legend(maxCount: maxCount),
            ],
          ),
          const SizedBox(height: 12),

          // ── Best 추천 카드 ─────────────────────────────────
          if (result.bestSlots.isNotEmpty)
            _BestSlotCard(
              room: room,
              result: result,
              bestMembers: _bestMembers(),
            ),

          const SizedBox(height: 14),

          // ── 히트맵 그리드 ──────────────────────────────────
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
                      final wd = _weekdays[date.weekday % 7];
                      final isWeekend = date.weekday == DateTime.saturday ||
                          date.weekday == DateTime.sunday;
                      return SizedBox(
                        width: _kCellW + 2,
                        child: Column(
                          children: [
                            Text(
                              '${date.month}/${date.day}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isWeekend
                                    ? AppTheme.dustyPink
                                    : AppTheme.chocolateDark.withValues(alpha: 0.6),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              wd,
                              style: TextStyle(
                                fontSize: 9,
                                color: isWeekend
                                    ? AppTheme.dustyPink
                                    : Colors.grey[500],
                                fontWeight: isWeekend
                                    ? FontWeight.w700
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
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.chocolateDark
                                          .withValues(alpha: 0.55),
                                      fontWeight: FontWeight.w600,
                                    ),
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

// ─── 히트 셀 ───────────────────────────────────────────────────────────────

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

  /// AppTheme.heatmapGradient: cream → blush → mid-pink → dustyPink → chocolate
  Color _cellColor() {
    if (count == 0) return const Color(0xFFF0E8E0); // 빈 셀: 따뜻한 크림
    final gradient = AppTheme.heatmapGradient;
    final ratio = maxCount > 1 ? (count - 1) / (maxCount - 1) : 1.0;
    final scaled = ratio * (gradient.length - 1);
    final lo = scaled.floor().clamp(0, gradient.length - 2);
    final hi = lo + 1;
    return Color.lerp(gradient[lo], gradient[hi], scaled - lo)!;
  }

  @override
  Widget build(BuildContext context) {
    final color = _cellColor();
    final ratio = maxCount > 1 ? (count - 1) / (maxCount - 1) : 1.0;
    final textWhite = count > 0 && ratio > 0.6;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: _kCellW,
        height: _kCellH,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          // best 슬롯: 테두리로 강조
          border: isBest
              ? Border.all(
                  color: AppTheme.chocolateDark.withValues(alpha: 0.55),
                  width: 1.5)
              : null,
        ),
        child: count > 0
            ? Center(
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    color: textWhite
                        ? Colors.white
                        : AppTheme.chocolateDark.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

// ─── 범례 ──────────────────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  final int maxCount;
  const _Legend({required this.maxCount});

  @override
  Widget build(BuildContext context) {
    final gradient = AppTheme.heatmapGradient;
    return Row(
      children: [
        Text('낮음', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
        const SizedBox(width: 4),
        ...List.generate(gradient.length, (i) {
          return Container(
            width: 13,
            height: 13,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: gradient[i],
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
        const SizedBox(width: 4),
        Text('$maxCount명',
            style: TextStyle(fontSize: 10, color: Colors.grey[500])),
      ],
    );
  }
}

// ─── Best 슬롯 추천 카드 ────────────────────────────────────────────────────

/// 연속된 best 슬롯을 시간 구간으로 병합 (최대 3개)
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

class _BestSlotCard extends StatelessWidget {
  final RoomModel room;
  final RoomResult result;
  final List<RoomMember> bestMembers;

  const _BestSlotCard({
    required this.room,
    required this.result,
    required this.bestMembers,
  });

  @override
  Widget build(BuildContext context) {
    final bestTimes = _bestSlotRanges(room, result.bestSlots);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EDE3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.dustyPink.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더: 아이콘 + 제목 + 아바타 스택
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.dustyPink.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: AppTheme.dustyPinkDark,
                  size: 15,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '가장 많이 겹치는 시간',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.chocolateDark,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (bestMembers.isNotEmpty) _AvatarStack(members: bestMembers),
            ],
          ),
          const SizedBox(height: 10),
          // 시간 범위 목록
          ...bestTimes.map((t) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: const BoxDecoration(
                        color: AppTheme.dustyPink,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      t,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.chocolateDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ─── 아바타 스택 ────────────────────────────────────────────────────────────

class _AvatarStack extends StatelessWidget {
  final List<RoomMember> members;
  const _AvatarStack({required this.members});

  @override
  Widget build(BuildContext context) {
    final visible = members.take(4).toList();
    const avatarR = 13.0;
    const overlap = 18.0;
    final w = overlap * (visible.length - 1) + avatarR * 2;

    return SizedBox(
      width: max(w, avatarR * 2),
      height: avatarR * 2,
      child: Stack(
        children: List.generate(visible.length, (i) {
          final m = visible[i];
          return Positioned(
            left: i * overlap,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF5EDE3), width: 1.5),
              ),
              child: CircleAvatar(
                radius: avatarR,
                backgroundColor: AppTheme.dustyPink.withValues(alpha: 0.3),
                backgroundImage: m.photoUrl != null
                    ? NetworkImage(m.photoUrl!)
                    : null,
                child: m.photoUrl == null
                    ? Text(
                        m.displayName.isNotEmpty
                            ? m.displayName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.chocolateDark,
                        ),
                      )
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─── 슬롯 멤버 바텀시트 ────────────────────────────────────────────────────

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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDD9D0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '${AppDateUtils.displayDate(startTime)}  '
              '${AppDateUtils.formatTime(startTime)} ~ $endStr',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppTheme.chocolateDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${members.length}명 가능',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),
            if (members.isEmpty)
              Text('가능한 멤버가 없어요',
                  style: TextStyle(color: Colors.grey[400]))
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: members
                    .map((m) => Chip(
                          avatar: CircleAvatar(
                            backgroundColor:
                                AppTheme.dustyPink.withValues(alpha: 0.2),
                            backgroundImage: m.photoUrl != null
                                ? NetworkImage(m.photoUrl!)
                                : null,
                            child: m.photoUrl == null
                                ? Text(
                                    m.displayName.isNotEmpty
                                        ? m.displayName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.chocolateDark),
                                  )
                                : null,
                          ),
                          label: Text(
                            m.displayName,
                            style: const TextStyle(fontSize: 13),
                          ),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                              color: const Color(0xFFEDD9D0).withValues(alpha: 0.6)),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
