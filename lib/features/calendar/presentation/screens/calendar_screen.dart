import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../data/models/category_model.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/calendar_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/custom_month_calendar.dart';
import 'event_edit_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import '../../../room/presentation/screens/room_list_screen.dart';
import '../../../room/presentation/screens/room_create_screen.dart';
import '../../../room/presentation/screens/room_join_screen.dart';
import '../../../../core/theme/app_theme.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSurveyPopup());
  }

  void _maybeShowSurveyPopup() {
    final uid = ref.read(currentUserProvider)?.uid ?? 'guest';
    final box = Hive.box(AppConstants.userBox);
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final key = 'survey_dismissed_$uid';
    final dismissed = box.get(key) as String?;
    if (dismissed == today || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _SurveyDialog(
        onDismissToday: () => box.put(key, today),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 로그인 전 저장된 초대 코드가 있으면 RoomJoinScreen으로 이동
    ref.listen(pendingRoomCodeProvider, (_, code) {
      if (code != null && code.isNotEmpty && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(pendingRoomCodeProvider.notifier).clear();
          setState(() => _selectedIndex = 1);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RoomJoinScreen(initialCode: code),
            ),
          );
        });
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _CalendarTab(onAddEvent: _addEvent),
          const RoomListScreen(),
          const NotificationScreen(),
          const ProfileScreen(),
        ],
      ),
      floatingActionButton: _buildFab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: '캘린더',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: '공유방',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none_outlined),
            activeIcon: Icon(Icons.notifications),
            label: '알림',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: '내정보',
          ),
        ],
      ),
    );
  }

  Widget? _buildFab() {
    if (_selectedIndex == 0) {
      return FloatingActionButton(
        heroTag: 'cal-add',
        onPressed: _addEvent,
        child: const Icon(Icons.add),
      );
    }
    if (_selectedIndex == 1) {
      return _RoomSpeedDial(key: const ValueKey('room-dial'));
    }
    return null;
  }

  void _addEvent() {
    final selected = ref.read(selectedDateProvider);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EventEditScreen(initialDate: selected)),
    );
  }
}

// ─── 캘린더 탭 ───────────────────────────────────────────────────────────────

class _CalendarTab extends ConsumerStatefulWidget {
  final VoidCallback onAddEvent;

  const _CalendarTab({required this.onAddEvent});

  @override
  ConsumerState<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<_CalendarTab> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return SafeArea(
      child: Column(
        children: [
          // ── 커스텀 헤더 ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '${_focusedMonth.month}월 ',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.chocolateDark,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextSpan(
                        text: '${_focusedMonth.year}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey[400],
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.search, color: Colors.grey[400], size: 22),
                  onPressed: () {},
                ),
                const SizedBox(width: 2),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.chocolateDark,
                  backgroundImage:
                      user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                  child: user?.photoURL == null
                      ? Text(
                          (user?.displayName?.isNotEmpty == true)
                              ? user!.displayName![0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),

          // ── 캘린더 그리드 ─────────────────────────────────────
          Expanded(
            child: CustomMonthCalendar(
              onDayTap: (date) => ref.read(selectedDateProvider.notifier).select(date),
              onDayLongPress: (date) => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EventEditScreen(initialDate: date)),
              ),
              onMonthChanged: (month) => setState(() => _focusedMonth = month),
            ),
          ),

          // ── 아젠다 패널 ───────────────────────────────────────
          const SizedBox(height: 200, child: _AgendaPanel()),
        ],
      ),
    );
  }
}

// ─── 아젠다 패널 ─────────────────────────────────────────────────────────────

class _AgendaPanel extends ConsumerWidget {
  const _AgendaPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dayEvents = ref.watch(eventsOnDateProvider(selectedDate));
    final categories = ref.watch(categoriesStreamProvider).value ?? [];

    final weekdays = ['일', '월', '화', '수', '목', '금', '토'];
    final weekday = weekdays[selectedDate.weekday % 7];

    Color dayColor;
    if (selectedDate.weekday == DateTime.sunday) {
      dayColor = AppTheme.dustyPink;
    } else if (selectedDate.weekday == DateTime.saturday) {
      dayColor = AppTheme.plumAccent;
    } else {
      dayColor = AppTheme.chocolateDark;
    }

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 0.5, color: const Color(0xFFEDD9D0)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Text(
                  weekday,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: dayColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${selectedDate.day}',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: dayColor,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 0.5, color: const Color(0xFFEDD9D0)),
          Expanded(
            child: dayEvents.isEmpty
                ? Center(
                    child: Text(
                      '일정이 없어요',
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                  )
                : ListView.separated(
                    itemCount: dayEvents.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 56, color: Color(0xFFF0E8E0)),
                    itemBuilder: (context, i) {
                      final event = dayEvents[i];
                      final cat = categories
                          .cast<CategoryModel?>()
                          .firstWhere((c) => c?.id == event.categoryId,
                              orElse: () => null);
                      final color = Color(cat?.colorValue ?? event.colorValue);

                      return ListTile(
                        leading: Container(
                          width: 4,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        title: Text(
                          event.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppTheme.chocolateDark,
                          ),
                        ),
                        subtitle: Text(
                          event.isAllDay
                              ? '하루 종일'
                              : '${_fmt(event.start)} – ${_fmt(event.end)}',
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                        trailing: Icon(Icons.chevron_right, color: Colors.grey[300]),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => EventEditScreen(event: event)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ─── 공유방 스피드다이얼 FAB ──────────────────────────────────────────────────

class _RoomSpeedDial extends StatefulWidget {
  const _RoomSpeedDial({super.key});

  @override
  State<_RoomSpeedDial> createState() => _RoomSpeedDialState();
}

class _RoomSpeedDialState extends State<_RoomSpeedDial> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_open) ...[
          _DialItem(
            heroTag: 'join-room',
            icon: Icons.vpn_key_rounded,
            label: '초대 코드로 참여',
            onTap: () {
              setState(() => _open = false);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RoomJoinScreen()),
              );
            },
          ),
          const SizedBox(height: 10),
          _DialItem(
            heroTag: 'create-room',
            icon: Icons.group_add_rounded,
            label: '방 만들기',
            onTap: () {
              setState(() => _open = false);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RoomCreateScreen()),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        FloatingActionButton(
          heroTag: 'room-main',
          onPressed: () => setState(() => _open = !_open),
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 200),
            turns: _open ? 0.125 : 0,
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

// ─── 설문 팝업 ────────────────────────────────────────────────────────────────

class _SurveyDialog extends StatelessWidget {
  final VoidCallback onDismissToday;
  const _SurveyDialog({required this.onDismissToday});

  static const _surveyUrl = 'https://forms.gle/XxRLRcLKAvbXAi1K7';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.dustyPink.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.edit_note_rounded,
                size: 30,
                color: AppTheme.dustyPinkDark,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '잠깐, 의견을 들려주세요!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.chocolateDark,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BulletRow(Icons.timer_outlined, '소요 시간: 약 3~4분'),
                  SizedBox(height: 8),
                  _BulletRow(
                    Icons.card_giftcard_rounded,
                    '응답자 중 10명 추첨\n→ 메가커피 아메리카노 쿠폰 증정 ☕',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final uri = Uri.parse(_surveyUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('설문 참여하기'),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    onDismissToday();
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[500],
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    '오늘 하루 그만보기',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _BulletRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.dustyPinkDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── 스피드다이얼 아이템 ──────────────────────────────────────────────────────

class _DialItem extends StatelessWidget {
  final String heroTag;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DialItem({
    required this.heroTag,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.chocolateDark.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 10),
        FloatingActionButton.small(
          heroTag: heroTag,
          onPressed: onTap,
          child: Icon(icon, size: 18),
        ),
      ],
    );
  }
}
