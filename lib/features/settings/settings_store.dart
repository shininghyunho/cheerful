import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../notifications/cheer_scheduler.dart';
import '../../notifications/notification_gateway.dart';

/// 사용자 설정을 저장하고, 바뀐 설정으로 알림을 다시 예약한다.
class SettingsStore {
  SettingsStore({required this._db, required this._scheduler});

  final AppDatabase _db;
  final CheerScheduler _scheduler;

  /// 스타일을 저장한다. 처음 저장하면 온보딩이 끝난 것으로 본다.
  Future<void> setStyle(CheerStyle style) async {
    await _db
        .into(_db.userSettings)
        .insertOnConflictUpdate(UserSettingsCompanion.insert(style: style));
    await _scheduler.reschedule();
  }

  Future<void> setTime(TimeSlot slot, int minuteOfDay) => _updateSlot(
    slot,
    NotificationSettingsCompanion(minuteOfDay: Value(minuteOfDay)),
  );

  Future<void> setEnabled(TimeSlot slot, bool enabled) =>
      _updateSlot(slot, NotificationSettingsCompanion(enabled: Value(enabled)));

  Future<void> _updateSlot(
    TimeSlot slot,
    NotificationSettingsCompanion change,
  ) async {
    await (_db.update(
      _db.notificationSettings,
    )..where((t) => t.slot.equalsValue(slot))).write(change);
    await _scheduler.reschedule(slot: slot);
  }
}

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(
    db: ref.watch(databaseProvider),
    scheduler: ref.watch(cheerSchedulerProvider),
  ),
);

/// 선택한 응원 스타일. 온보딩 전이면 null.
final cheerStyleProvider = StreamProvider<CheerStyle?>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.userSettings)
      .watchSingleOrNull()
      .map((setting) => setting?.style);
});

/// 알림 설정 3개. 아침, 오후, 밤 순서.
final notificationSettingsProvider = StreamProvider<List<NotificationSetting>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.notificationSettings)
      .watch()
      .map((rows) => rows..sort((a, b) => a.slot.index - b.slot.index));
});

/// 기기에서 이 앱의 알림이 켜져 있는지. 앱으로 돌아올 때마다 다시 확인한다.
final notificationsEnabledProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationGatewayProvider).areNotificationsEnabled(),
);
