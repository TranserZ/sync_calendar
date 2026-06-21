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
      body: roomsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('오류: $e')),
        data: (rooms) {
          if (rooms.isEmpty) {
            return _EmptyState(onCreate: () => _goCreate(context));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rooms.length,
            itemBuilder: (ctx, i) => _RoomCard(room: rooms[i]),
          );
        },
      ),
      // FAB는 CalendarScreen의 스피드다이얼로 통합됨
    );
  }

  void _goCreate(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomCreateScreen()));
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.group_add, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('공유 방이 없어요', style: TextStyle(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 8),
          const Text(
            '방을 만들거나 초대 코드로 참여해보세요',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends ConsumerWidget {
  final RoomModel room;
  const _RoomCard({required this.room});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startDate = '${room.dateStart.month}/${room.dateStart.day}';
    final endDate = '${room.dateEnd.month}/${room.dateEnd.day}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.group, color: AppTheme.primary),
        ),
        title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$startDate ~ $endDate · ${room.slotMinutes}분 단위'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RoomDetailScreen(roomId: room.id)),
        ),
      ),
    );
  }
}
