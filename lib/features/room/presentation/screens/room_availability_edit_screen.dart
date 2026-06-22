import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/room_provider.dart';

/// 로딩 래퍼: Firestore에서 내 슬롯을 받아 편집기로 전달
class RoomAvailabilityEditScreen extends ConsumerWidget {
  final RoomModel room;
  const RoomAvailabilityEditScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid ?? '';
    final availAsync = ref.watch(roomAvailabilityProvider(room.id));

    return availAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('오류: $e'))),
      data: (list) {
        final my = list.cast<RoomAvailability?>().firstWhere(
          (a) => a?.uid == uid,
          orElse: () => null,
        );
        final initial = my != null
            ? List<bool>.from(my.slots)
            : List<bool>.filled(room.totalSlots, true);
        return _AvailabilityEditor(room: room, initialSlots: initial);
      },
    );
  }
}

// ─── 편집기 ────────────────────────────────────────────────────

class _AvailabilityEditor extends ConsumerStatefulWidget {
  final RoomModel room;
  final List<bool> initialSlots;
  const _AvailabilityEditor({required this.room, required this.initialSlots});

  @override
  ConsumerState<_AvailabilityEditor> createState() => _AvailabilityEditorState();
}

class _AvailabilityEditorState extends ConsumerState<_AvailabilityEditor> {
  late List<bool> _slots;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _slots = List<bool>.from(widget.initialSlots);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(roomNotifierProvider.notifier)
          .saveManualSlots(widget.room.id, _slots);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('저장 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    final slotsPerDay =
        ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;
    const weekdays = ['일', '월', '화', '수', '목', '금', '토'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('내 가능 시간 편집'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('저장',
                    style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          // 범례 + 전체 선택/해제
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
            child: Row(
              children: [
                _Legend(color: AppTheme.primary.withValues(alpha: 0.75), label: '가능'),
                const SizedBox(width: 16),
                _Legend(
                    color: const Color(0xFFEEEEEE),
                    label: '불가능',
                    bordered: true),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(
                      () => _slots = List<bool>.filled(room.totalSlots, true)),
                  child: const Text('전체 가능'),
                ),
                TextButton(
                  onPressed: () => setState(
                      () => _slots = List<bool>.filled(room.totalSlots, false)),
                  child: const Text('전체 불가능'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // 그리드
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 날짜 헤더
                      Row(
                        children: [
                          const SizedBox(width: 54),
                          ...List.generate(days, (d) {
                            final date =
                                room.dateStart.add(Duration(days: d));
                            final wd = weekdays[date.weekday % 7];
                            final isWeekend =
                                date.weekday == DateTime.saturday ||
                                    date.weekday == DateTime.sunday;
                            return SizedBox(
                              width: 48,
                              child: Column(
                                children: [
                                  Text(
                                    '${date.month}/${date.day}',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold),
                                    textAlign: TextAlign.center,
                                  ),
                                  Text(
                                    wd,
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: isWeekend
                                          ? Colors.red
                                          : Colors.grey,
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

                      // 슬롯 행
                      ...List.generate(slotsPerDay, (s) {
                        final minuteOffset =
                            room.dayStartHour * 60 + s * room.slotMinutes;
                        final hour = minuteOffset ~/ 60;
                        final minute = minuteOffset % 60;

                        return Row(
                          children: [
                            SizedBox(
                              width: 54,
                              height: 32,
                              child: minute == 0
                                  ? Align(
                                      alignment: Alignment.centerRight,
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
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
                              final available =
                                  idx < _slots.length && _slots[idx];
                              return GestureDetector(
                                onTap: () {
                                  if (idx < _slots.length) {
                                    setState(() => _slots[idx] = !_slots[idx]);
                                  }
                                },
                                child: Container(
                                  width: 46,
                                  height: 30,
                                  margin: const EdgeInsets.all(1),
                                  decoration: BoxDecoration(
                                    color: available
                                        ? AppTheme.primary
                                            .withValues(alpha: 0.75)
                                        : const Color(0xFFEEEEEE),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool bordered;
  const _Legend(
      {required this.color, required this.label, this.bordered = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: bordered ? Border.all(color: Colors.grey[300]!) : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
