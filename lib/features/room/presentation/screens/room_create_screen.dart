import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/user_prefs_provider.dart';
import 'room_availability_edit_screen.dart';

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
  late int _dayStartHour;
  late int _dayEndHour;
  late int _slotMinutes;
  bool _creating = false;

  static const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPrefsProvider);
    _dayStartHour = prefs.dayStartHour;
    _dayEndHour = prefs.dayEndHour;
    _slotMinutes = prefs.slotMinutes;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) =>
      '${d.month}월 ${d.day}일 (${_weekdays[d.weekday % 7]})';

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

  Future<void> _pickHour({required bool isStart}) async {
    final current = isStart ? _dayStartHour : _dayEndHour;
    final hours = isStart ? List.generate(24, (i) => i) : List.generate(24, (i) => i + 1);
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppTheme.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isStart ? '시작 시간 선택' : '종료 시간 선택'),
        children: hours
            .map((h) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, h),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${h.toString().padLeft(2, '0')}:00',
                      style: TextStyle(
                        fontWeight: h == current ? FontWeight.w700 : FontWeight.w400,
                        color: h == current
                            ? AppTheme.chocolateDark
                            : Colors.grey[700],
                        fontSize: 15,
                      ),
                    ),
                  ),
                ))
            .toList(),
      ),
    );
    if (result != null) {
      setState(() {
        if (isStart) {
          _dayStartHour = result;
        } else {
          _dayEndHour = result;
        }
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
      final name = _nameCtrl.text.trim();
      final roomId = await ref.read(roomNotifierProvider.notifier).createRoom(
            name: name,
            dateStart: _dateStart,
            dateEnd: _dateEnd,
            dayStartHour: _dayStartHour,
            dayEndHour: _dayEndHour,
            slotMinutes: _slotMinutes,
          );
      // 로컬에 RoomModel 구성 → Firestore 재조회 없이 availability 편집 화면으로
      final ownerUid = ref.read(currentUserProvider)?.uid ?? '';
      final localRoom = RoomModel(
        id: roomId,
        name: name,
        ownerUid: ownerUid,
        dateStart: _dateStart,
        dateEnd: _dateEnd,
        dayStartHour: _dayStartHour,
        dayEndHour: _dayEndHour,
        slotMinutes: _slotMinutes,
        createdAt: DateTime.now(),
      );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RoomAvailabilityEditScreen(room: localRoom, fromCreate: true),
          ),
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
    final days = _dateEnd.difference(_dateStart).inDays + 1;

    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(title: const Text('공유 방 만들기')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            // ── 방 이름 ────────────────────────────────────────
            const _SectionLabel('방 이름'),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  hintText: '예) 6월 여행 일정 조율',
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? '방 이름을 입력해 주세요' : null,
              ),
            ),
            const SizedBox(height: 24),

            // ── 공유 기간 ──────────────────────────────────────
            const _SectionLabel('공유 기간'),
            InkWell(
              onTap: _pickDateRange,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_fmtDate(_dateStart)}  —  ${_fmtDate(_dateEnd)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.chocolateDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$days일간',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.calendar_today_outlined,
                        color: Colors.grey[400], size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── 하루 중 시간 범위 ──────────────────────────────
            const _SectionLabel('하루 중 시간 범위'),
            Row(
              children: [
                Expanded(child: _TimeCard(
                  time: '${_dayStartHour.toString().padLeft(2, '0')}:00',
                  onTap: () => _pickHour(isStart: true),
                )),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('—',
                      style: TextStyle(color: Colors.grey[400], fontSize: 20)),
                ),
                Expanded(child: _TimeCard(
                  time: '${_dayEndHour.toString().padLeft(2, '0')}:00',
                  onTap: () => _pickHour(isStart: false),
                )),
              ],
            ),
            const SizedBox(height: 24),

            // ── 시간 슬롯 단위 ─────────────────────────────────
            const _SectionLabel('시간 슬롯 단위'),
            Row(
              children: [15, 30, 60].map((m) {
                final selected = _slotMinutes == m;
                final label = m == 60 ? '1시간' : '$m분';
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _slotMinutes = m),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.chocolateDark
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppTheme.chocolateDark
                              : const Color(0xFFEDD9D0),
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.grey[600],
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),

            // ── 프라이버시 배너 ────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0EBF8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline_rounded,
                      color: AppTheme.dustyPinkDark, size: 17),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '방을 만들면 내 가능시간을 먼저 입력하게 됩니다.\n일정 내용은 서버로 전송되지 않아요.',
                      style: const TextStyle(
                        color: AppTheme.dustyPinkDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── 생성 버튼 ──────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _creating ? null : _create,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _creating
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('방 만들고 초대하기',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 보조 위젯 ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  final String time;
  final VoidCallback onTap;

  const _TimeCard({required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              time,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.chocolateDark,
              ),
            ),
            Icon(Icons.access_time, color: Colors.grey[400], size: 16),
          ],
        ),
      ),
    );
  }
}
