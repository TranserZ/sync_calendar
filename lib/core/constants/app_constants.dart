class AppConstants {
  static const String appName = 'Sync Schedule';

  // Firestore collections
  static const String usersCol = 'users';
  static const String eventsCol = 'events';
  static const String categoriesCol = 'categories';
  static const String roomsCol = 'rooms';
  static const String membersCol = 'members';
  static const String availabilityCol = 'availability';
  static const String resultDoc = 'result';

  // Hive box names
  static const String eventsBox = 'events_box';
  static const String categoriesBox = 'categories_box';
  static const String userBox = 'user_box';

  // Slot defaults
  static const int defaultSlotMinutes = 30;
  static const int defaultDayStartHour = 9;
  static const int defaultDayEndHour = 24;
}
