import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../widgets/availability_heatmap.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'room_availability_edit_screen.dart';

class RoomDetailScreen extends ConsumerWidget {
  final String roomId;
  const RoomDetailScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomProvider(roomId));

    return roomAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('오류: $e'))),
      data: (room) {
        if (room == null) {
          return const Scaffold(body: Center(child: Text('방을 찾을 수 없어요')));
        }
        return _RoomDetailBody(room: room);
      },
    );
  }
}

class _RoomDetailBody extends ConsumerStatefulWidget {
  final RoomModel room;
  const _RoomDetailBody({required this.room});

  @override
  ConsumerState<_RoomDetailBody> createState() => _RoomDetailBodyState();
}

class _RoomDetailBodyState extends ConsumerState<_RoomDetailBody> {
  bool _checkedFirstEntry = false;

  Future<void> _onMenuSelected(String value) async {
    final room = widget.room;
    final notifier = ref.read(roomNotifierProvider.notifier);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    switch (value) {
      case 'edit':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => RoomAvailabilityEditScreen(room: room),
          ),
        );

      case 'refresh':
        await notifier.refreshMyAvailability(room.id);
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('내 가능 시간이 업데이트됐어요')),
        );

      case 'leave':
        _checkedFirstEntry = true;
        final ok = await _confirmDialog(
            '방 나가기', '방에서 나가면 내 가능 시간 데이터도 삭제됩니다.\n나가시겠어요?');
        if (!ok || !mounted) return;
        await notifier.leaveRoom(room.id);
        if (mounted) navigator.pop();

      case 'delete':
        _checkedFirstEntry = true;
        final ok = await _confirmDialog(
            '방 삭제', '방을 삭제하면 모든 멤버 데이터가 삭제됩니다.\n정말 삭제하시겠어요?');
        if (!ok || !mounted) return;
        await notifier.deleteRoom(room.id);
        if (mounted) navigator.pop();
    }
  }

  Future<bool> _confirmDialog(String title, String content) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('취소')),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(title,
                      style: const TextStyle(color: Colors.red))),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final membersAsync = ref.watch(roomMembersProvider(room.id));
    final resultAsync = ref.watch(roomResultProvider(room.id));
    final availabilitiesAsync = ref.watch(roomAvailabilityProvider(room.id));
    final currentUid = ref.watch(currentUserProvider)?.uid ?? '';
    final isOwner = room.ownerUid == currentUid;

    // 첫진입 감지: availability doc이 없으면 편집 화면으로 자동 이동
    ref.listen(roomAvailabilityProvider(room.id), (_, next) {
      if (_checkedFirstEntry) return;
      next.whenData((list) {
        _checkedFirstEntry = true;
        final hasMySlots = list.any((a) => a.uid == currentUid);
        if (!hasMySlots && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RoomAvailabilityEditScreen(room: room),
                ),
              );
            }
          });
        }
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          room.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareRoom(context, room.id),
          ),
          PopupMenuButton<String>(
            onSelected: _onMenuSelected,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_calendar_rounded),
                  title: Text('내 가능 시간 편집'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.sync_rounded),
                  title: Text('내 가능 시간 새로고침'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: isOwner ? 'delete' : 'leave',
                child: ListTile(
                  leading: Icon(
                    isOwner ? Icons.delete_forever_rounded : Icons.exit_to_app_rounded,
                    color: Colors.red,
                  ),
                  title: Text(
                    isOwner ? '방 삭제' : '방 나가기',
                    style: const TextStyle(color: Colors.red),
                  ),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _RoomInfoCard(room: room)),

          SliverToBoxAdapter(
            child: membersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (members) => _MembersSection(
                members: members,
                availabilities: availabilitiesAsync.value ?? [],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: resultAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (result) {
                if (result == null) {
                  return const _EmptyHeatmapPlaceholder();
                }
                return AvailabilityHeatmap(
                  room: room,
                  result: result,
                  availabilities: availabilitiesAsync.value ?? [],
                  members: membersAsync.value ?? [],
                );
              },
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.of(context).padding.bottom + 24,
            ),
          ),
        ],
      ),
    );
  }

  void _shareRoom(BuildContext context, String roomId) {
    Clipboard.setData(ClipboardData(text: roomId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('초대 코드가 복사됐어요: $roomId'),
        action: SnackBarAction(label: '확인', onPressed: () {}),
      ),
    );
  }
}

// ─── 방 정보 카드 ─────────────────────────────────────────────────────────────

class _RoomInfoCard extends StatelessWidget {
  final RoomModel room;
  const _RoomInfoCard({required this.room});

  @override
  Widget build(BuildContext context) {
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDD9D0)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.dustyPink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$days일간',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.dustyPinkDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _InfoRow(
            icon: Icons.date_range_rounded,
            label: '기간',
            value:
                '${AppDateUtils.displayDate(room.dateStart)} ~ ${AppDateUtils.displayDate(room.dateEnd)}',
          ),
          const Divider(height: 1, indent: 20, endIndent: 20, color: Color(0xFFF0E8E0)),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: '시간',
            value: '${room.dayStartHour}:00 ~ ${room.dayEndHour}:00',
          ),
          const Divider(height: 1, indent: 20, endIndent: 20, color: Color(0xFFF0E8E0)),
          _InfoRow(
            icon: Icons.timelapse_rounded,
            label: '단위',
            value: '${room.slotMinutes}분',
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, isLast ? 18 : 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.dustyPinkDark),
          const SizedBox(width: 10),
          SizedBox(
            width: 36,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: AppTheme.chocolateDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 멤버 섹션 ────────────────────────────────────────────────────────────────

class _MembersSection extends StatelessWidget {
  final List<RoomMember> members;
  final List<RoomAvailability> availabilities;

  const _MembersSection({
    required this.members,
    required this.availabilities,
  });

  @override
  Widget build(BuildContext context) {
    final respondedUids = availabilities.map((a) => a.uid).toSet();
    final respondedCount = members.where((m) => respondedUids.contains(m.uid)).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDD9D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Row(
              children: [
                const Icon(Icons.people_rounded,
                    size: 18, color: AppTheme.dustyPinkDark),
                const SizedBox(width: 8),
                Text(
                  '멤버 ${members.length}명',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.chocolateDark,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: respondedCount == members.length
                        ? AppTheme.dustyPink.withValues(alpha: 0.12)
                        : const Color(0xFFF0E8E0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$respondedCount/${members.length} 응답',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: respondedCount == members.length
                          ? AppTheme.dustyPinkDark
                          : Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF0E8E0)),
          ...members.asMap().entries.map((entry) {
            final idx = entry.key;
            final m = entry.value;
            final hasResponded = respondedUids.contains(m.uid);
            final isLast = idx == members.length - 1;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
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
                                  color: AppTheme.chocolateDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          m.displayName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.chocolateDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: hasResponded
                              ? AppTheme.dustyPink.withValues(alpha: 0.12)
                              : const Color(0xFFF0E8E0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hasResponded ? '응답 완료' : '미응답',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hasResponded
                                ? AppTheme.dustyPinkDark
                                : Colors.grey[500],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(0xFFF0E8E0)),
              ],
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ─── 히트맵 빈 상태 ────────────────────────────────────────────────────────────

class _EmptyHeatmapPlaceholder extends StatelessWidget {
  const _EmptyHeatmapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDD9D0)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.dustyPink.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bar_chart_rounded,
                size: 28, color: AppTheme.dustyPinkDark),
          ),
          const SizedBox(height: 16),
          const Text(
            '아직 응답한 멤버가 없어요',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppTheme.chocolateDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '가능한 시간을 입력해 주세요',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
        ],
      ),
    );
  }
}
