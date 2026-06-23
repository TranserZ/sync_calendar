import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/room_provider.dart';
import 'room_detail_screen.dart';

// ─── 로딩 래퍼 ──────────────────────────────────────────────────────────────

/// [fromCreate]: true면 저장 후 RoomDetailScreen으로 pushReplacement
class RoomAvailabilityEditScreen extends ConsumerWidget {
  final RoomModel room;
  final bool fromCreate;

  const RoomAvailabilityEditScreen({
    super.key,
    required this.room,
    this.fromCreate = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid ?? '';
    final availAsync = ref.watch(roomAvailabilityProvider(room.id));

    return availAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppTheme.cream,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('오류: $e'))),
      data: (list) {
        final my = list.cast<RoomAvailability?>().firstWhere(
          (a) => a?.uid == uid,
          orElse: () => null,
        );
        // 저장된 슬롯이 없으면 캘린더 기반으로 계산
        final initial = my != null
            ? List<bool>.from(my.slots)
            : ref.read(roomNotifierProvider.notifier).computeSlots(room);
        return _AvailabilityEditor(
          room: room,
          initialSlots: initial,
          fromCreate: fromCreate,
        );
      },
    );
  }
}

// ─── 편집기 ────────────────────────────────────────────────────────────────

class _AvailabilityEditor extends ConsumerStatefulWidget {
  final RoomModel room;
  final List<bool> initialSlots;
  final bool fromCreate;

  const _AvailabilityEditor({
    required this.room,
    required this.initialSlots,
    required this.fromCreate,
  });

  @override
  ConsumerState<_AvailabilityEditor> createState() => _AvailabilityEditorState();
}

class _AvailabilityEditorState extends ConsumerState<_AvailabilityEditor> {
  late List<bool> _slots;
  bool _saving = false;

  // 드래그 상태
  bool? _dragMode;   // true = 가능으로, false = 불가능으로
  bool _isDragging = false;

  // 가로 스크롤 컨트롤러 (날짜 많을 때)
  final _hScrollCtrl = ScrollController();
  // 셀 그리드 컨테이너 Key (globalToLocal 위치 계산용)
  final _cellGridKey = GlobalKey();

  // 레이아웃 상수
  static const double _kCellW   = 52.0;
  static const double _kCellH   = 44.0;
  static const double _kTimeW   = 54.0;
  static const double _kHeaderH = 52.0;
  static const double _kGap     = 4.0;

  static const List<String> _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  @override
  void initState() {
    super.initState();
    _slots = List<bool>.from(widget.initialSlots);
  }

  @override
  void dispose() {
    _hScrollCtrl.dispose();
    super.dispose();
  }

  // ─── 드래그 포인터 핸들러 ─────────────────────────────────────────────────

  /// 포인터가 셀 그리드 영역(날짜 헤더 아래)에 있는지 확인
  bool _isInCellArea(Offset globalPos) {
    final box = _cellGridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return false;
    final local = box.globalToLocal(globalPos);
    return local.dy >= _kHeaderH &&
        local.dx >= 0 &&
        local.dx <= box.size.width &&
        local.dy <= box.size.height;
  }

  void _onPointerDown(PointerDownEvent event, int days, int slotsPerDay) {
    // 셀 영역이 아니면 무시 → 외부 스크롤뷰가 정상 처리
    if (!_isInCellArea(event.position)) return;
    final (col, row) = _getCell(event.position, days, slotsPerDay);
    if (col < 0 || row < 0) return;
    final idx = col * slotsPerDay + row;
    if (idx >= _slots.length) return;
    setState(() {
      _isDragging = true;
      _dragMode = !_slots[idx];
      _slots[idx] = _dragMode!;
    });
  }

  void _onPointerMove(PointerMoveEvent event, int days, int slotsPerDay) {
    if (!_isDragging || _dragMode == null) return;
    final (col, row) = _getCell(event.position, days, slotsPerDay);
    if (col < 0 || row < 0) return;
    final idx = col * slotsPerDay + row;
    if (idx < _slots.length && _slots[idx] != _dragMode) {
      setState(() => _slots[idx] = _dragMode!);
    }
  }

  void _onPointerUp() {
    if (_isDragging) {
      setState(() {
        _isDragging = false;
        _dragMode = null;
      });
    }
  }

  /// 글로벌 포인터 위치 → 그리드 (col, row)
  (int col, int row) _getCell(Offset globalPos, int days, int slotsPerDay) {
    final box = _cellGridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return (-1, -1);
    final local = box.globalToLocal(globalPos);
    if (local.dy < _kHeaderH || local.dx < 0) return (-1, -1);
    final y = local.dy - _kHeaderH;
    final x = local.dx;
    final col = (x / (_kCellW + _kGap)).floor();
    final row = (y / (_kCellH + _kGap)).floor();
    if (col < 0 || col >= days || row < 0 || row >= slotsPerDay) return (-1, -1);
    return (col, row);
  }

  // ─── 저장 ────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(roomNotifierProvider.notifier)
          .saveManualSlots(widget.room.id, _slots);
      if (mounted) {
        if (widget.fromCreate) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => RoomDetailScreen(roomId: widget.room.id),
            ),
          );
        } else {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('저장 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ─── 빌드 ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    final slotsPerDay =
        ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;

    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        title: Text(
          room.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // Listener를 body 최상위로 올려 수직 드래그 vs 스크롤 충돌 방지:
      // - 셀 영역 밖 터치 → _isDragging=false → 스크롤뷰 정상 작동
      // - 셀 영역 터치 → _isDragging=true → 양쪽 스크롤뷰 NeverScrollable
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _onPointerDown(e, days, slotsPerDay),
        onPointerMove: (e) => _onPointerMove(e, days, slotsPerDay),
        onPointerUp: (_) => _onPointerUp(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                // 드래그 중엔 외부(수직) 스크롤도 잠금
                physics: _isDragging
                    ? const NeverScrollableScrollPhysics()
                    : const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 서브 타이틀 ───────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Text(
                        '겹치는 일정은 자동으로 제외했어요.\n드래그해서 직접 조정할 수 있어요.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          height: 1.55,
                        ),
                      ),
                    ),

                    // ── 프라이버시 배너 ────────────────────────────────
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0EBF8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: AppTheme.dustyPinkDark,
                            size: 17,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '서버엔 가능 여부(O/X)만 올라가요.\n일정 내용은 절대 전송되지 않습니다.',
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

                    // ── 그리드 ─────────────────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTimeColumn(slotsPerDay, room),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            controller: _hScrollCtrl,
                            physics: _isDragging
                                ? const NeverScrollableScrollPhysics()
                                : const ClampingScrollPhysics(),
                            child: Container(
                              key: _cellGridKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildDateHeader(days, room),
                                  _buildCellGrid(days, slotsPerDay),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── 범례 ───────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Legend(color: AppTheme.dustyPink, label: '가능'),
                          const SizedBox(width: 28),
                          _Legend(
                            color: const Color(0xFFF0E8E0),
                            label: '불가능',
                            bordered: true,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // ── 저장 버튼 (하단 고정, SafeArea로 내비게이션 바 여백) ──
            SafeArea(
              top: false,
              child: Container(
                color: AppTheme.cream,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('내 가능시간 저장',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── 보조 빌더 ───────────────────────────────────────────────────────────

  Widget _buildTimeColumn(int slotsPerDay, RoomModel room) {
    return SizedBox(
      width: _kTimeW,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(height: _kHeaderH),
          ...List.generate(slotsPerDay, (s) {
            final minuteOffset = room.dayStartHour * 60 + s * room.slotMinutes;
            final hour   = minuteOffset ~/ 60;
            final minute = minuteOffset % 60;
            final isHour = minute == 0;
            return SizedBox(
              height: _kCellH + _kGap,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    isHour
                        ? '${hour.toString().padLeft(2, '0')}:00'
                        : '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isHour ? FontWeight.w600 : FontWeight.w400,
                      color: isHour
                          ? AppTheme.chocolateDark.withValues(alpha: 0.7)
                          : Colors.grey[400],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDateHeader(int days, RoomModel room) {
    return SizedBox(
      height: _kHeaderH,
      child: Row(
        children: List.generate(days, (d) {
          final date = room.dateStart.add(Duration(days: d));
          final wd = _weekdays[date.weekday % 7];
          final isWeekend = date.weekday == DateTime.saturday ||
              date.weekday == DateTime.sunday;
          return SizedBox(
            width: _kCellW + _kGap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  wd,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isWeekend ? AppTheme.dustyPink : AppTheme.chocolateDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${date.day}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCellGrid(int days, int slotsPerDay) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(slotsPerDay, (row) {
        return Row(
          children: List.generate(days, (col) {
            final idx = col * slotsPerDay + row;
            final available = idx < _slots.length && _slots[idx];
            return Container(
              width: _kCellW,
              height: _kCellH,
              margin: const EdgeInsets.only(right: _kGap, bottom: _kGap),
              decoration: BoxDecoration(
                color: available
                    ? AppTheme.dustyPink
                    : const Color(0xFFF0E8E0),
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        );
      }),
    );
  }
}

// ─── 범례 ──────────────────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool bordered;

  const _Legend({required this.color, required this.label, this.bordered = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: bordered
                ? Border.all(color: const Color(0xFFDDD0C5))
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(fontSize: 13, color: AppTheme.chocolateDark)),
      ],
    );
  }
}
