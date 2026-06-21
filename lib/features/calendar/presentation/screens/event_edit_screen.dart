import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/event_model.dart';
import '../providers/calendar_provider.dart';
import '../../../../core/theme/app_theme.dart';

// ─── Repeat helpers ─────────────────────────────────────────────────────────

String _weekdayKor(int wd) {
  // DateTime.monday=1 ... DateTime.sunday=7
  const names = ['', '월', '화', '수', '목', '금', '토', '일'];
  return names[wd];
}

String _nthKor(int n) {
  const names = ['', '첫', '두', '세', '네', '다섯'];
  return n > 0 && n < names.length ? names[n] : '$n';
}

String repeatLabel(String type, DateTime startDate) {
  final wd = _weekdayKor(startDate.weekday);
  final nth = _nthKor(((startDate.day - 1) ~/ 7) + 1);
  switch (type) {
    case 'none':
      return '반복 안 함';
    case 'daily':
      return '매일';
    case 'weekly':
      return '매주 $wd요일';
    case 'weekdays':
      return '평일 (월-금)';
    case 'monthlyWeekday':
      return '매월 $nth번째 $wd요일';
    case 'monthlyDate':
      return '매월 ${startDate.day}일';
    case 'yearly':
      return '매년';
    default:
      return '반복 안 함';
  }
}

// ─── Main screen ────────────────────────────────────────────────────────────

class EventEditScreen extends ConsumerStatefulWidget {
  final EventModel? event;
  final DateTime? initialDate;

  const EventEditScreen({super.key, this.event, this.initialDate});

  @override
  ConsumerState<EventEditScreen> createState() => _EventEditScreenState();
}

class _EventEditScreenState extends ConsumerState<EventEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _memoCtrl;
  late DateTime _start;
  late DateTime _end;
  late bool _isAllDay;
  String? _categoryId;
  int _colorValue = AppTheme.categoryColors.first.toARGB32();
  String _repeatType = 'none';
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _memoCtrl = TextEditingController(text: e?.memo ?? '');
    final base = widget.initialDate ?? DateTime.now();
    _start = e?.start ?? DateTime(base.year, base.month, base.day, 9);
    _end = e?.end ?? DateTime(base.year, base.month, base.day, 10);
    _isAllDay = e?.isAllDay ?? false;
    _categoryId = e?.categoryId;
    _colorValue = e?.colorValue ?? AppTheme.categoryColors.first.toARGB32();
    _repeatType = e?.repeatType ?? 'none';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _start : _end;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;

    if (_isAllDay) {
      setState(() {
        if (isStart) {
          _start = date;
        } else {
          _end = date;
        }
      });
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _start = dt;
        if (_end.isBefore(_start)) _end = _start.add(const Duration(hours: 1));
      } else {
        _end = dt;
      }
    });
  }

  void _showRepeatSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _RepeatSheet(
        startDate: _start,
        current: _repeatType,
        onSelected: (value) {
          setState(() => _repeatType = value);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final notifier = ref.read(eventNotifierProvider.notifier);
      final cats = ref.read(categoriesStreamProvider).value ?? [];
      final catId = _categoryId ?? (cats.isNotEmpty ? cats.first.id : 'personal');

      if (_isEditing) {
        await notifier.updateEvent(
          widget.event!.copyWith(
            title: _titleCtrl.text.trim(),
            start: _start,
            end: _end,
            categoryId: catId,
            colorValue: _colorValue,
            memo: _memoCtrl.text.trim(),
            isAllDay: _isAllDay,
            repeatType: _repeatType,
          ),
        );
      } else {
        await notifier.addEvent(notifier.buildNew(
          title: _titleCtrl.text.trim(),
          start: _start,
          end: _end,
          categoryId: catId,
          colorValue: _colorValue,
          memo: _memoCtrl.text.trim(),
          isAllDay: _isAllDay,
          repeatType: _repeatType,
        ));
      }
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

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('일정 삭제'),
        content: const Text('이 일정을 삭제할까요?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(eventNotifierProvider.notifier).deleteEvent(widget.event!.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesStreamProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '일정 수정' : '일정 추가'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _delete,
            ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('저장', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 제목
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: '제목',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? '제목을 입력해 주세요' : null,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),

            // 종일 여부
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('종일'),
              value: _isAllDay,
              onChanged: (v) => setState(() => _isAllDay = v),
              activeThumbColor: AppTheme.primary,
            ),

            // 시작 시간
            _DateTimeTile(
              label: '시작',
              dateTime: _start,
              isAllDay: _isAllDay,
              onTap: () => _pickDateTime(isStart: true),
            ),

            // 종료 시간
            _DateTimeTile(
              label: '종료',
              dateTime: _end,
              isAllDay: _isAllDay,
              onTap: () => _pickDateTime(isStart: false),
            ),
            const SizedBox(height: 8),

            // 반복
            const Divider(height: 1),
            InkWell(
              onTap: _showRepeatSheet,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.repeat, color: AppTheme.primary, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        repeatLabel(_repeatType, _start),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),

            // 카테고리
            if (categories.isNotEmpty)
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: '카테고리',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                initialValue: _categoryId ?? categories.first.id,
                items: categories
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Row(children: [
                            CircleAvatar(
                              radius: 8,
                              backgroundColor: Color(c.colorValue),
                            ),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ]),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _categoryId = v;
                    final cat = categories.firstWhere((c) => c.id == v);
                    _colorValue = cat.colorValue;
                  });
                },
              ),
            const SizedBox(height: 16),

            // 색상 선택
            const Text('색상', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: AppTheme.categoryColors.map((color) {
                final selected = color.toARGB32() == _colorValue;
                return GestureDetector(
                  onTap: () => setState(() => _colorValue = color.toARGB32()),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: Colors.black87, width: 3)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // 메모
            TextFormField(
              controller: _memoCtrl,
              decoration: const InputDecoration(
                labelText: '메모',
                prefixIcon: Icon(Icons.notes),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Repeat bottom sheet ────────────────────────────────────────────────────

class _RepeatSheet extends StatelessWidget {
  final DateTime startDate;
  final String current;
  final void Function(String) onSelected;

  const _RepeatSheet({
    required this.startDate,
    required this.current,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final wd = _weekdayKor(startDate.weekday);
    final nth = _nthKor(((startDate.day - 1) ~/ 7) + 1);
    final day = startDate.day;

    final options = [
      ('none', '반복 안 함'),
      ('daily', '매일'),
      ('weekly', '매주 $wd요일'),
      ('weekdays', '평일 (월-금)'),
      ('monthlyWeekday', '매월 $nth번째 $wd요일'),
      ('monthlyDate', '매월 $day일'),
      ('yearly', '매년'),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('반복',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ),
          const Divider(height: 0),
          ...options.map((opt) => InkWell(
                onTap: () => onSelected(opt.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 13),
                  child: Row(
                    children: [
                      Icon(
                        current == opt.$1
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: current == opt.$1
                            ? AppTheme.primary
                            : Colors.grey[400],
                        size: 20,
                      ),
                      const SizedBox(width: 14),
                      Text(opt.$2, style: const TextStyle(fontSize: 15)),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 8),
        ],
        ),
      ),
    );
  }
}

// ─── Date/time tile ─────────────────────────────────────────────────────────

class _DateTimeTile extends StatelessWidget {
  final String label;
  final DateTime dateTime;
  final bool isAllDay;
  final VoidCallback onTap;

  const _DateTimeTile({
    required this.label,
    required this.dateTime,
    required this.isAllDay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr =
        '${dateTime.year}년 ${dateTime.month}월 ${dateTime.day}일';
    final timeStr = isAllDay
        ? ''
        : '  ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        label == '시작' ? Icons.play_circle_outline : Icons.stop_circle_outlined,
        color: AppTheme.primary,
      ),
      title: Text(label),
      subtitle: Text('$dateStr$timeStr'),
      onTap: onTap,
    );
  }
}
