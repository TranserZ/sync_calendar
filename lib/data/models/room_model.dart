import 'package:cloud_firestore/cloud_firestore.dart';

class RoomModel {
  final String id;
  final String name;
  final String ownerUid;
  final DateTime dateStart;
  final DateTime dateEnd;
  final int dayStartHour;
  final int dayEndHour;
  final int slotMinutes;
  final DateTime createdAt;

  RoomModel({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.dateStart,
    required this.dateEnd,
    required this.dayStartHour,
    required this.dayEndHour,
    required this.slotMinutes,
    required this.createdAt,
  });

  int get totalSlots {
    final days = dateEnd.difference(dateStart).inDays + 1;
    final slotsPerDay = ((dayEndHour - dayStartHour) * 60) ~/ slotMinutes;
    return days * slotsPerDay;
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'ownerUid': ownerUid,
        'memberUids': [ownerUid],
        'dateStart': Timestamp.fromDate(dateStart),
        'dateEnd': Timestamp.fromDate(dateEnd),
        'dayStartHour': dayStartHour,
        'dayEndHour': dayEndHour,
        'slotMinutes': slotMinutes,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory RoomModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RoomModel(
      id: doc.id,
      name: d['name'] as String? ?? '',
      ownerUid: d['ownerUid'] as String? ?? '',
      dateStart: (d['dateStart'] as Timestamp).toDate(),
      dateEnd: (d['dateEnd'] as Timestamp).toDate(),
      dayStartHour: d['dayStartHour'] as int? ?? 9,
      dayEndHour: d['dayEndHour'] as int? ?? 24,
      slotMinutes: d['slotMinutes'] as int? ?? 30,
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

class RoomMember {
  final String uid;
  final String displayName;
  final String? photoUrl;
  final DateTime joinedAt;

  RoomMember({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    required this.joinedAt,
  });

  factory RoomMember.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RoomMember(
      uid: doc.id,
      displayName: d['displayName'] as String? ?? '',
      photoUrl: d['photoUrl'] as String?,
      joinedAt: d['joinedAt'] != null
          ? (d['joinedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

class RoomAvailability {
  final String uid;
  final List<bool> slots;
  final DateTime updatedAt;

  RoomAvailability({
    required this.uid,
    required this.slots,
    required this.updatedAt,
  });

  Map<String, dynamic> toFirestore() => {
        'slots': slots,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  factory RoomAvailability.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final rawSlots = d['slots'] as List<dynamic>? ?? [];
    return RoomAvailability(
      uid: doc.id,
      slots: rawSlots.map((e) => e as bool).toList(),
      updatedAt: d['updatedAt'] != null
          ? (d['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

class RoomResult {
  final List<int> countPerSlot;
  final List<int> bestSlots;

  RoomResult({required this.countPerSlot, required this.bestSlots});

  factory RoomResult.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RoomResult(
      countPerSlot: (d['countPerSlot'] as List<dynamic>? ?? [])
          .map((e) => e as int)
          .toList(),
      bestSlots: (d['bestSlots'] as List<dynamic>? ?? [])
          .map((e) => e as int)
          .toList(),
    );
  }
}
