import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/event_model.dart';
import '../../core/constants/app_constants.dart';

class EventRepository {
  final FirebaseFirestore _firestore;
  final Box _box;

  EventRepository({required FirebaseFirestore firestore, required Box box})
      : _firestore = firestore,
        _box = box;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _firestore.collection(AppConstants.usersCol).doc(uid).collection(AppConstants.eventsCol);

  // ─── Firestore ───────────────────────────────────────────────
  Stream<List<EventModel>> watchEvents(String uid) {
    return _col(uid).orderBy('start').snapshots().map(
          (snap) => snap.docs.map(EventModel.fromFirestore).toList(),
        );
  }

  Future<void> addEvent(String uid, EventModel event) async {
    await _col(uid).doc(event.id).set(event.toFirestore());
    _saveToHive(event);
  }

  Future<void> updateEvent(String uid, EventModel event) async {
    await _col(uid).doc(event.id).update(event.toFirestore());
    _saveToHive(event);
  }

  Future<void> deleteEvent(String uid, String eventId) async {
    await _col(uid).doc(eventId).delete();
    _box.delete(eventId);
  }

  // ─── Hive (local cache) ──────────────────────────────────────
  List<EventModel> getCachedEvents() {
    return _box.values
        .whereType<Map>()
        .map((m) => EventModel.fromHive(m))
        .toList();
  }

  void _saveToHive(EventModel event) {
    _box.put(event.id, event.toHive());
  }

  Future<void> syncFromFirestore(String uid) async {
    final snap = await _col(uid).get();
    for (final doc in snap.docs) {
      final event = EventModel.fromFirestore(doc);
      _saveToHive(event);
    }
  }
}
