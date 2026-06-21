import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String categoryId;
  final int colorValue;
  final String memo;
  final bool isAllDay;
  final String uid;
  // 반복 설정: 'none' | 'daily' | 'weekly' | 'weekdays' | 'monthlyDate' | 'monthlyWeekday' | 'yearly'
  final String repeatType;
  final DateTime? repeatEndDate;

  EventModel({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.categoryId,
    required this.colorValue,
    this.memo = '',
    this.isAllDay = false,
    required this.uid,
    this.repeatType = 'none',
    this.repeatEndDate,
  });

  EventModel copyWith({
    String? id,
    String? title,
    DateTime? start,
    DateTime? end,
    String? categoryId,
    int? colorValue,
    String? memo,
    bool? isAllDay,
    String? uid,
    String? repeatType,
    DateTime? repeatEndDate,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: end ?? this.end,
      categoryId: categoryId ?? this.categoryId,
      colorValue: colorValue ?? this.colorValue,
      memo: memo ?? this.memo,
      isAllDay: isAllDay ?? this.isAllDay,
      uid: uid ?? this.uid,
      repeatType: repeatType ?? this.repeatType,
      repeatEndDate: repeatEndDate ?? this.repeatEndDate,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'start': Timestamp.fromDate(start),
        'end': Timestamp.fromDate(end),
        'categoryId': categoryId,
        'colorValue': colorValue,
        'memo': memo,
        'isAllDay': isAllDay,
        'uid': uid,
        'repeatType': repeatType,
        'repeatEndDate':
            repeatEndDate != null ? Timestamp.fromDate(repeatEndDate!) : null,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return EventModel(
      id: doc.id,
      title: d['title'] as String? ?? '',
      start: (d['start'] as Timestamp).toDate(),
      end: (d['end'] as Timestamp).toDate(),
      categoryId: d['categoryId'] as String? ?? '',
      colorValue: d['colorValue'] as int? ?? 0xFF4A90D9,
      memo: d['memo'] as String? ?? '',
      isAllDay: d['isAllDay'] as bool? ?? false,
      uid: d['uid'] as String? ?? '',
      repeatType: d['repeatType'] as String? ?? 'none',
      repeatEndDate: d['repeatEndDate'] != null
          ? (d['repeatEndDate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toHive() => {
        'id': id,
        'title': title,
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'categoryId': categoryId,
        'colorValue': colorValue,
        'memo': memo,
        'isAllDay': isAllDay,
        'uid': uid,
        'repeatType': repeatType,
        'repeatEndDate': repeatEndDate?.millisecondsSinceEpoch,
      };

  factory EventModel.fromHive(Map<dynamic, dynamic> map) => EventModel(
        id: map['id'] as String,
        title: map['title'] as String? ?? '',
        start: DateTime.fromMillisecondsSinceEpoch(map['start'] as int),
        end: DateTime.fromMillisecondsSinceEpoch(map['end'] as int),
        categoryId: map['categoryId'] as String? ?? '',
        colorValue: map['colorValue'] as int? ?? 0xFF4A90D9,
        memo: map['memo'] as String? ?? '',
        isAllDay: map['isAllDay'] as bool? ?? false,
        uid: map['uid'] as String? ?? '',
        repeatType: map['repeatType'] as String? ?? 'none',
        repeatEndDate: map['repeatEndDate'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['repeatEndDate'] as int)
            : null,
      );
}
