import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import 'room_detail_screen.dart';

class RoomCreateScreen extends ConsumerStatefulWidget {
  const RoomCreateScreen({super.key});

  @override
  ConsumerState<RoomCreateScreen> createState() => _RoomCreateScreenState();
}

class _RoomCreateScreenState extends ConsumerState<RoomCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  DateTime _dateStart = DateTime.now();
  DateTime _dateEnd = DateTime.now().add(const Duration(days: 6));
  int _dayStartHour = AppConstants.defaultDayStartHour;
  int _dayEndHour = AppConstants.defaultDayEndHour;
  int _slotMinutes = AppConstants.defaultSlotMinutes;
  bool _creating = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _dateStart, end: _dateEnd),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dateStart = picked.start;
        _dateEnd = picked.end;
      });
    }
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dayEndHour <= _dayStartHour) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('종료 시간이 시작 시간보다 커야 해요')),
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final roomId = await ref.read(roomNotifierProvider.notifier).createRoom(
            name: _nameCtrl.text.trim(),
            dateStart: _dateStart,
            dateEnd: _dateEnd,
            dayStartHour: _dayStartHour,
            dayEndHour: _dayEndHour,
            slotMinutes: _slotMinutes,
          );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => RoomDetailScreen(roomId: roomId)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('방 생성 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final startStr =
        '${_dateStart.year}.${_dateStart.month.toString().padLeft(2, '0')}.${_dateStart.day.toString().padLeft(2, '0')}';
    final endStr =
        '${_dateEnd.year}.${_dateEnd.month.toString().padLeft(2, '0')}.${_dateEnd.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('공유 방 만들기')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 방 이름
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: '방 이름',
                prefixIcon: Icon(Icons.group),
                hintText: '예) 6월 여행 일정 조율',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? '방 이름을 입력해 주세요' : null,
            ),
            const SizedBox(height: 20),

            // 날짜 범위
            const _SectionLabel('공유 기간'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.date_range, color: AppTheme.primary),
                title: Text('$startStr  →  $endStr'),
                subtitle: Text(
                    '${_dateEnd.difference(_dateStart).inDays + 1}일간'),
                trailing: const Icon(Icons.edit, size: 18),
                onTap: _pickDateRange,
              ),
            ),
            const SizedBox(height: 20),

            // 하루 중 시간 범위
            const _SectionLabel('하루 중 시간 범위'),
            Row(
              children: [
                Expanded(
                  child: _HourDropdown(
                    label: '시작',
                    value: _dayStartHour,
                    onChanged: (v) => setState(() => _dayStartHour = v),
                    range: List.generate(24, (i) => i),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HourDropdown(
                    label: '종료',
                    value: _dayEndHour,
                    onChanged: (v) => setState(() => _dayEndHour = v),
                    range: List.generate(24, (i) => i + 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 슬롯 단위
            const _SectionLabel('시간 단위'),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 15, label: Text('15분')),
                ButtonSegment(value: 30, label: Text('30분')),
                ButtonSegment(value: 60, label: Text('1시간')),
              ],
              selected: {_slotMinutes},
              onSelectionChanged: (s) => setState(() => _slotMinutes = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppTheme.primary,
                selectedForegroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _creating ? null : _create,
              child: _creating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('방 만들기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
    );
  }
}

class _HourDropdown extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final List<int> range;

  const _HourDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.range,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      decoration: InputDecoration(labelText: label),
      initialValue: value,
      items: range
          .map((h) => DropdownMenuItem(
                value: h,
                child: Text('$h:00'),
              ))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
