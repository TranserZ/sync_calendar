import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';

class UserPrefs {
  final int dayStartHour;
  final int dayEndHour;
  final int slotMinutes;

  const UserPrefs({
    required this.dayStartHour,
    required this.dayEndHour,
    required this.slotMinutes,
  });

  UserPrefs copyWith({int? dayStartHour, int? dayEndHour, int? slotMinutes}) =>
      UserPrefs(
        dayStartHour: dayStartHour ?? this.dayStartHour,
        dayEndHour: dayEndHour ?? this.dayEndHour,
        slotMinutes: slotMinutes ?? this.slotMinutes,
      );
}

class UserPrefsNotifier extends Notifier<UserPrefs> {
  static const _startKey = 'pref_dayStartHour';
  static const _endKey = 'pref_dayEndHour';
  static const _slotKey = 'pref_slotMinutes';

  Box get _box => Hive.box(AppConstants.userBox);

  @override
  UserPrefs build() => UserPrefs(
        dayStartHour:
            _box.get(_startKey, defaultValue: AppConstants.defaultDayStartHour) as int,
        dayEndHour:
            _box.get(_endKey, defaultValue: AppConstants.defaultDayEndHour) as int,
        slotMinutes:
            _box.get(_slotKey, defaultValue: AppConstants.defaultSlotMinutes) as int,
      );

  Future<void> setDayStartHour(int v) async {
    await _box.put(_startKey, v);
    state = state.copyWith(dayStartHour: v);
  }

  Future<void> setDayEndHour(int v) async {
    await _box.put(_endKey, v);
    state = state.copyWith(dayEndHour: v);
  }

  Future<void> setSlotMinutes(int v) async {
    await _box.put(_slotKey, v);
    state = state.copyWith(slotMinutes: v);
  }
}

final userPrefsProvider =
    NotifierProvider<UserPrefsNotifier, UserPrefs>(UserPrefsNotifier.new);
