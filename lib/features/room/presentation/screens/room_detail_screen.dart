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
    // context를 async gap 이전에 캡처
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
        // 첫진입 감지 차단: 스트림 업데이트로 인해 편집 화면이 잘못 push되는 것 방지
        _checkedFirstEntry = true;
        final ok = await _confirmDialog('방 나가기', '방에서 나가면 내 가능 시간 데이터도 삭제됩니다.\n나가시겠어요?');
        if (!ok || !mounted) return;
        await notifier.leaveRoom(room.id);
        if (mounted) navigator.pop();

      case 'delete':
        // 첫진입 감지 차단: 삭제 직후 스트림이 빈 목록을 emit해도 편집 화면 push 안 됨
        _checkedFirstEntry = true;
        final ok = await _confirmDialog('방 삭제', '방을 삭제하면 모든 멤버 데이터가 삭제됩니다.\n정말 삭제하시겠어요?');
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
        title: Text(room.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareRoom(context, room.id),
          ),
          PopupMenuButton<String>(
            onSelected: _onMenuSelected,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_calendar),
                  title: Text('내 가능 시간 편집'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.sync),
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
                    isOwner ? Icons.delete_forever : Icons.exit_to_app,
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
              data: (members) => _MembersSection(members: members),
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
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        '아직 응답한 멤버가 없어요.\n가능한 시간을 입력해 주세요.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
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

class _RoomInfoCard extends StatelessWidget {
  final RoomModel room;
  const _RoomInfoCard({required this.room});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InfoRow(
              icon: Icons.date_range,
              label: '기간',
              value:
                  '${AppDateUtils.displayDate(room.dateStart)} ~ ${AppDateUtils.displayDate(room.dateEnd)}',
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.access_time,
              label: '시간 범위',
              value: '${room.dayStartHour}:00 ~ ${room.dayEndHour}:00',
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.timer,
              label: '단위',
              value: '${room.slotMinutes}분',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primary),
        const SizedBox(width: 8),
        Text('$label  ', style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(
          child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

class _MembersSection extends StatelessWidget {
  final List<RoomMember> members;
  const _MembersSection({required this.members});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('멤버 ${members.length}명',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: members
                .map((m) => Chip(
                      avatar: CircleAvatar(
                        backgroundImage: m.photoUrl != null
                            ? NetworkImage(m.photoUrl!)
                            : null,
                        child: m.photoUrl == null
                            ? const Icon(Icons.person, size: 16)
                            : null,
                      ),
                      label: Text(m.displayName),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
