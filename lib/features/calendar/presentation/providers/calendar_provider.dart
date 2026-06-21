import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../data/models/event_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/event_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../utils/recurrence.dart';

// ─── Repository providers ────────────────────────────────────

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(
    firestore: FirebaseFirestore.instance,
    box: Hive.box(AppConstants.eventsBox),
  );
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(
    firestore: FirebaseFirestore.instance,
    box: Hive.box(AppConstants.categoriesBox),
  );
});

// ─── Event providers ─────────────────────────────────────────

final eventsStreamProvider = StreamProvider<List<EventModel>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  final repo = ref.watch(eventRepositoryProvider);
  return repo.watchEvents(user.uid);
});

class _SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();

  void select(DateTime date) => state = date;
}

final selectedDateProvider =
    NotifierProvider<_SelectedDateNotifier, DateTime>(_SelectedDateNotifier.new);

final eventsOnDateProvider = Provider.family<List<EventModel>, DateTime>((ref, date) {
  final events = ref.watch(eventsStreamProvider).value ?? [];
  return events.where((e) => occursOnDate(e, date)).toList();
});

// ─── Category providers ──────────────────────────────────────

final categoriesStreamProvider = StreamProvider<List<CategoryModel>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  final repo = ref.watch(categoryRepositoryProvider);
  return repo.watchCategories(user.uid);
});

// ─── Event CRUD notifier ─────────────────────────────────────

class EventNotifier extends Notifier<void> {
  @override
  void build() {}

  EventRepository get _repo => ref.read(eventRepositoryProvider);
  String get _uid => ref.read(currentUserProvider)!.uid;

  Future<void> addEvent(EventModel event) => _repo.addEvent(_uid, event);
  Future<void> updateEvent(EventModel event) => _repo.updateEvent(_uid, event);
  Future<void> deleteEvent(String eventId) => _repo.deleteEvent(_uid, eventId);

  EventModel buildNew({
    required String title,
    required DateTime start,
    required DateTime end,
    required String categoryId,
    required int colorValue,
    String memo = '',
    bool isAllDay = false,
    String repeatType = 'none',
    DateTime? repeatEndDate,
  }) {
    return EventModel(
      id: const Uuid().v4(),
      title: title,
      start: start,
      end: end,
      categoryId: categoryId,
      colorValue: colorValue,
      memo: memo,
      isAllDay: isAllDay,
      uid: _uid,
      repeatType: repeatType,
      repeatEndDate: repeatEndDate,
    );
  }
}

final eventNotifierProvider = NotifierProvider<EventNotifier, void>(EventNotifier.new);

// ─── Category CRUD notifier ──────────────────────────────────

class CategoryNotifier extends Notifier<void> {
  @override
  void build() {}

  CategoryRepository get _repo => ref.read(categoryRepositoryProvider);
  String get _uid => ref.read(currentUserProvider)!.uid;

  Future<void> addCategory(CategoryModel cat) => _repo.addCategory(_uid, cat);
  Future<void> updateCategory(CategoryModel cat) => _repo.updateCategory(_uid, cat);
  Future<void> deleteCategory(String catId) => _repo.deleteCategory(_uid, catId);
  Future<void> initDefaults() => _repo.initDefaults(_uid);
}

final categoryNotifierProvider =
    NotifierProvider<CategoryNotifier, void>(CategoryNotifier.new);
