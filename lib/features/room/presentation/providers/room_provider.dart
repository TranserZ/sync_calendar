import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../data/models/room_model.dart';
import '../../../../data/models/event_model.dart';
import '../../../../data/repositories/room_repository.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../calendar/presentation/providers/calendar_provider.dart';

final roomRepositoryProvider = Provider<RoomRepository>((ref) {
  return RoomRepository(firestore: FirebaseFirestore.instance);
});

// ─── Room lists ──────────────────────────────────────────────

final myRoomsProvider = StreamProvider<List<RoomModel>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(roomRepositoryProvider).watchMyRooms(user.uid);
});

// ─── Single room ──────────────────────────────────────────────

// 방 정보는 생성 후 변경되지 않으므로 FutureProvider로 단순화
final roomProvider = FutureProvider.family<RoomModel?, String>((ref, roomId) {
  return ref.watch(roomRepositoryProvider).getRoom(roomId);
});

final roomMembersProvider = StreamProvider.family<List<RoomMember>, String>((ref, roomId) {
  return ref.watch(roomRepositoryProvider).watchMembers(roomId);
});

final roomAvailabilityProvider =
    StreamProvider.family<List<RoomAvailability>, String>((ref, roomId) {
  return ref.watch(roomRepositoryProvider).watchAvailability(roomId);
});

// ─── 클라이언트 사이드 교집합 계산 (Cloud Functions 불필요) ──────

final roomResultProvider =
    Provider.family<AsyncValue<RoomResult?>, String>((ref, roomId) {
  final availabilityAsync = ref.watch(roomAvailabilityProvider(roomId));

  return availabilityAsync.whenData((availabilities) {
    if (availabilities.isEmpty) return null;

    final slotCount = availabilities.first.slots.length;
    if (slotCount == 0) return null;

    // 슬롯별 가용 인원 수 집계
    final countPerSlot = List<int>.filled(slotCount, 0);
    for (final av in availabilities) {
      for (var i = 0; i < av.slots.length && i < slotCount; i++) {
        if (av.slots[i]) countPerSlot[i]++;
      }
    }

    // 최대 겹치는 슬롯 = bestSlots
    final maxCount =
        countPerSlot.isEmpty ? 0 : countPerSlot.reduce((a, b) => a > b ? a : b);
    final bestSlots = <int>[
      for (var i = 0; i < slotCount; i++)
        if (maxCount > 0 && countPerSlot[i] == maxCount) i,
    ];

    return RoomResult(countPerSlot: countPerSlot, bestSlots: bestSlots);
  });
});

// ─── Room CRUD notifier ──────────────────────────────────────

class RoomNotifier extends Notifier<void> {
  @override
  void build() {}

  RoomRepository get _repo => ref.read(roomRepositoryProvider);
  String get _uid => ref.read(currentUserProvider)!.uid;

  Future<void> leaveRoom(String roomId) =>
      _repo.leaveRoom(roomId: roomId, uid: _uid);

  Future<void> deleteRoom(String roomId) => _repo.deleteRoom(roomId);

  Future<String> createRoom({
    required String name,
    required DateTime dateStart,
    required DateTime dateEnd,
    required int dayStartHour,
    required int dayEndHour,
    required int slotMinutes,
  }) async {
    final room = RoomModel(
      id: const Uuid().v4(),
      name: name,
      ownerUid: _uid,
      dateStart: dateStart,
      dateEnd: dateEnd,
      dayStartHour: dayStartHour,
      dayEndHour: dayEndHour,
      slotMinutes: slotMinutes,
      createdAt: DateTime.now(),
    );
    await _repo.createRoom(room);

    // 방장을 members 서브컬렉션에도 등록
    final user = ref.read(currentUserProvider)!;
    await _repo.joinRoom(
      roomId: room.id,
      uid: user.uid,
      displayName: user.displayName ?? '이름 없음',
      photoUrl: user.photoURL,
    );

    return room.id;
  }

  Future<void> joinRoom(String roomId) async {
    final user = ref.read(currentUserProvider)!;
    await _repo.joinRoom(
      roomId: roomId,
      uid: user.uid,
      displayName: user.displayName ?? '이름 없음',
      photoUrl: user.photoURL,
    );
    // availability는 사용자가 직접 편집 화면에서 설정 (첫진입 감지 흐름)
  }

  Future<void> refreshMyAvailability(String roomId) async {
    final room = await _repo.getRoom(roomId);
    if (room != null) await _uploadMyAvailability(room);
  }

  /// 개인 일정 → 불리언 슬롯 배열로 변환 후 업로드
  /// 서버에는 true/false 배열만 올라가고 원본 일정 내용은 전송되지 않음
  Future<void> _uploadMyAvailability(RoomModel room) async {
    // 이벤트 스트림이 아직 로드 중이면 future로 대기
    final asyncEvents = ref.read(eventsStreamProvider);
    final List<EventModel> events;
    if (asyncEvents.hasValue) {
      events = asyncEvents.value!;
    } else {
      try {
        events = await ref.read(eventsStreamProvider.future);
      } catch (_) {
        return; // 로드 실패 시 업로드 건너뜀
      }
    }
    final slots = _computeSlots(room, events);
    await _repo.saveAvailability(room.id, _uid, slots);
  }

  /// 슬롯별 일정 겹침 여부로 판단 (인덱스 변환 방식 → 오류 없음)
  /// 종일 일정, 자정 걸치는 일정 모두 정확하게 처리
  List<bool> _computeSlots(RoomModel room, List<EventModel> events) {
    final slotsPerDay =
        ((room.dayEndHour - room.dayStartHour) * 60) ~/ room.slotMinutes;
    final days = room.dateEnd.difference(room.dateStart).inDays + 1;
    final total = days * slotsPerDay;
    final slots = List<bool>.filled(total, true);

    for (var dayIdx = 0; dayIdx < days; dayIdx++) {
      final day = room.dateStart.add(Duration(days: dayIdx));
      for (var slotIdx = 0; slotIdx < slotsPerDay; slotIdx++) {
        final minuteOffset = slotIdx * room.slotMinutes;
        final slotStart = DateTime(
          day.year, day.month, day.day,
          room.dayStartHour + minuteOffset ~/ 60,
          minuteOffset % 60,
        );
        final slotEnd = slotStart.add(Duration(minutes: room.slotMinutes));

        for (final event in events) {
          // 슬롯과 일정이 겹치면 busy
          if (event.start.isBefore(slotEnd) && event.end.isAfter(slotStart)) {
            slots[dayIdx * slotsPerDay + slotIdx] = false;
            break;
          }
        }
      }
    }
    return slots;
  }

  Future<void> saveManualSlots(String roomId, List<bool> slots) async {
    await _repo.saveAvailability(roomId, _uid, slots);
  }

  /// 캘린더 일정 기반으로 슬롯 계산 (업로드 없음 — 편집 화면 초기값용)
  List<bool> computeSlots(RoomModel room) {
    final events = ref.read(eventsStreamProvider).value ?? [];
    return _computeSlots(room, events);
  }
}

final roomNotifierProvider = NotifierProvider<RoomNotifier, void>(RoomNotifier.new);
