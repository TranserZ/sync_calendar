import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/category_model.dart';
import '../providers/calendar_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/custom_month_calendar.dart';
import 'event_edit_screen.dart';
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
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: CircleAvatar(
              radius: 16,
              backgroundImage:
                  user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
              child: user?.photoURL == null
                  ? const Icon(Icons.person, size: 18)
                  : null,
            ),
            onPressed: _showProfileMenu,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _CalendarView(),
          RoomListScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_month), label: '캘린더'),
          NavigationDestination(icon: Icon(Icons.group), label: '공유 방'),
        ],
      ),
      // 탭에 따라 FAB 역할 전환: 캘린더=일정추가, 공유방=스피드다이얼
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              heroTag: 'cal-add',
              onPressed: _addEvent,
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : _RoomSpeedDial(key: const ValueKey('room-dial')),
    );
  }

  void _addEvent() {
    final selected = ref.read(selectedDateProvider);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EventEditScreen(initialDate: selected)),
    );
  }

  void _showProfileMenu() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('프로필'),
        content: Text(ref.read(currentUserProvider)?.displayName ?? ''),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('로그아웃', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authServiceProvider).signOut();
    }
  }
}

// ─── 공유방 스피드다이얼 FAB ──────────────────────────────────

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
            icon: Icons.vpn_key,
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
            icon: Icons.group_add,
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
          backgroundColor: AppTheme.primary,
          onPressed: () => setState(() => _open = !_open),
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 200),
            turns: _open ? 0.125 : 0,
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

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
            color: Colors.black87,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 13)),
        ),
        const SizedBox(width: 10),
        FloatingActionButton.small(
          heroTag: heroTag,
          backgroundColor: AppTheme.primary,
          onPressed: onTap,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ],
    );
  }
}

// ─── 캘린더 뷰 ────────────────────────────────────────────────

class _CalendarView extends ConsumerWidget {
  const _CalendarView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Expanded(
          child: CustomMonthCalendar(
            onDayTap: (date) {
              ref.read(selectedDateProvider.notifier).select(date);
            },
            onDayLongPress: (date) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EventEditScreen(initialDate: date),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 200, child: _AgendaPanel()),
      ],
    );
  }
}

// ─── 아젠다 패널 ──────────────────────────────────────────────

class _AgendaPanel extends ConsumerWidget {
  const _AgendaPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dayEvents = ref.watch(eventsOnDateProvider(selectedDate));
    final categories = ref.watch(categoriesStreamProvider).value ?? [];

    final weekdays = ['일', '월', '화', '수', '목', '금', '토'];
    final weekday = weekdays[selectedDate.weekday % 7];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Text(
                weekday,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: selectedDate.weekday == DateTime.saturday
                      ? Colors.blue
                      : selectedDate.weekday == DateTime.sunday
                          ? Colors.red
                          : Colors.grey[700],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${selectedDate.day}',
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: dayEvents.isEmpty
              ? Center(
                  child: Text(
                    '일정이 없습니다',
                    style:
                        TextStyle(color: Colors.grey[500], fontSize: 14),
                  ),
                )
              : ListView.separated(
                  itemCount: dayEvents.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 56),
                  itemBuilder: (context, i) {
                    final event = dayEvents[i];
                    final cat = categories
                        .cast<CategoryModel?>()
                        .firstWhere((c) => c?.id == event.categoryId,
                            orElse: () => null);
                    final color =
                        Color(cat?.colorValue ?? event.colorValue);

                    return ListTile(
                      leading: Container(
                        width: 4,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      title: Text(event.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w500)),
                      subtitle: Text(
                        event.isAllDay
                            ? '하루 종일'
                            : '${_fmt(event.start)} – ${_fmt(event.end)}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey[600]),
                      ),
                      trailing: Icon(Icons.chevron_right,
                          color: Colors.grey[400]),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EventEditScreen(event: event),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
