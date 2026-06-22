import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/room_model.dart';
import '../../core/constants/app_constants.dart';

class RoomRepository {
  final FirebaseFirestore _firestore;

  RoomRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection(AppConstants.roomsCol);

  // ─── Room CRUD ───────────────────────────────────────────────
  Future<String> createRoom(RoomModel room) async {
    final ref = _rooms.doc(room.id);
    await ref.set(room.toFirestore());
    return ref.id;
  }

  Stream<List<RoomModel>> watchMyRooms(String uid) {
    return _rooms
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(RoomModel.fromFirestore).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<RoomModel>> watchMemberRooms(String uid) {
    return _rooms
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(RoomModel.fromFirestore).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<RoomModel?> getRoom(String roomId) async {
    final doc = await _rooms.doc(roomId).get();
    if (!doc.exists) return null;
    return RoomModel.fromFirestore(doc);
  }

  Future<void> deleteRoom(String roomId) async {
    final batch = _firestore.batch();
    // 서브컬렉션 삭제 후 방 문서 삭제
    for (final col in [AppConstants.membersCol, AppConstants.availabilityCol]) {
      final snap = await _rooms.doc(roomId).collection(col).get();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(_rooms.doc(roomId));
    await batch.commit();
  }

  Future<void> leaveRoom({required String roomId, required String uid}) async {
    final batch = _firestore.batch();
    batch.delete(_rooms.doc(roomId).collection(AppConstants.membersCol).doc(uid));
    batch.delete(_rooms.doc(roomId).collection(AppConstants.availabilityCol).doc(uid));
    batch.update(_rooms.doc(roomId), {
      'memberUids': FieldValue.arrayRemove([uid]),
    });
    await batch.commit();
  }

  // ─── Members ─────────────────────────────────────────────────
  Future<void> joinRoom({
    required String roomId,
    required String uid,
    required String displayName,
    String? photoUrl,
  }) async {
    final batch = _firestore.batch();
    final memberRef = _rooms
        .doc(roomId)
        .collection(AppConstants.membersCol)
        .doc(uid);
    batch.set(memberRef, {
      'displayName': displayName,
      'photoUrl': photoUrl,
      'joinedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_rooms.doc(roomId), {
      'memberUids': FieldValue.arrayUnion([uid]),
    });
    await batch.commit();
  }

  Stream<List<RoomMember>> watchMembers(String roomId) {
    return _rooms
        .doc(roomId)
        .collection(AppConstants.membersCol)
        .snapshots()
        .map((s) => s.docs.map(RoomMember.fromFirestore).toList());
  }

  // ─── Availability ─────────────────────────────────────────────
  Future<void> saveAvailability(String roomId, String uid, List<bool> slots) async {
    await _rooms
        .doc(roomId)
        .collection(AppConstants.availabilityCol)
        .doc(uid)
        .set({'slots': slots, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Stream<List<RoomAvailability>> watchAvailability(String roomId) {
    return _rooms
        .doc(roomId)
        .collection(AppConstants.availabilityCol)
        .snapshots()
        .map((s) => s.docs.map(RoomAvailability.fromFirestore).toList());
  }

  Stream<RoomResult?> watchResult(String roomId) {
    return _rooms
        .doc(roomId)
        .collection('results')
        .doc(AppConstants.resultDoc)
        .snapshots()
        .map((s) => s.exists ? RoomResult.fromFirestore(s) : null);
  }
}
