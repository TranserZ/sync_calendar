import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../data/models/room_model.dart';
import '../../../../core/theme/app_theme.dart';
import 'room_create_screen.dart';
import 'room_detail_screen.dart';

class RoomListScreen extends ConsumerWidget {
  const RoomListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomsAsync = ref.watch(myRoomsProvider);

    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        title: const Text(
          '공유방',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        automaticallyImplyLeading: false,
      ),
      body: roomsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('오류: $e')),
        data: (rooms) {
          if (rooms.isEmpty) {
            return _EmptyState(
              onCreate: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RoomCreateScreen()),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: rooms.length,
            itemBuilder: (ctx, i) => _RoomCard(room: rooms[i]),
          );
        },
      ),
    );
  }
}

// ─── 빈 상태 ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppTheme.dustyPink.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.group_add_rounded,
                size: 42,
                color: AppTheme.dustyPink.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '아직 공유 방이 없어요',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.chocolateDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '방을 만들거나 초대 코드로 참여해보세요',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('방 만들기'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 방 카드 ───────────────────────────────────────────────────────────────

class _RoomCard extends ConsumerWidget {
  final RoomModel room;
  const _RoomCard({required this.room});

  String _fmtDate(DateTime d) => '${d.month}월 ${d.day}일';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RoomDetailScreen(roomId: room.id)),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 왼쪽 아이콘
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.dustyPink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.group_rounded,
                  color: AppTheme.dustyPink,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),

              // 가운데: 이름 + 날짜
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppTheme.chocolateDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fmtDate(room.dateStart)} ~ ${_fmtDate(room.dateEnd)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // 오른쪽: 기간 뱃지 + 화살표
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.chocolateDark.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$days일간',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.chocolateDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
