import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../widgets/availability_heatmap.dart';

class RoomDetailScreen extends ConsumerWidget {
  final String roomId;
  const RoomDetailScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomProvider(roomId));

    return roomAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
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
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(roomNotifierProvider.notifier).refreshMyAvailability(widget.room.id);
      }
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        ref.read(roomNotifierProvider.notifier).refreshMyAvailability(widget.room.id);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final membersAsync = ref.watch(roomMembersProvider(room.id));
    final resultAsync = ref.watch(roomResultProvider(room.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(room.name),
        actions: [
          // 초대 코드 공유
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareRoom(context, room.id),
          ),
          // 내 가용시간 새로고침
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '내 가능 시간 업데이트',
            onPressed: () async {
              await ref.read(roomNotifierProvider.notifier).refreshMyAvailability(room.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('내 가능 시간이 업데이트됐어요')),
                );
              }
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // 방 정보 헤더
          SliverToBoxAdapter(
            child: _RoomInfoCard(room: room),
          ),

          // 멤버 목록
          SliverToBoxAdapter(
            child: membersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (members) => _MembersSection(members: members),
            ),
          ),

          // 히트맵 (이슈5: 안드로이드 하단 바에 가려지지 않도록 SafeArea 패딩 포함)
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
                return AvailabilityHeatmap(room: room, result: result);
              },
            ),
          ),

          // 안드로이드 내비게이션 바 높이만큼 하단 여백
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
                        backgroundImage:
                            m.photoUrl != null ? NetworkImage(m.photoUrl!) : null,
                        child:
                            m.photoUrl == null ? const Icon(Icons.person, size: 16) : null,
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
