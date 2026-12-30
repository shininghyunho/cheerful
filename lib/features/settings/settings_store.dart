import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../notifications/cheer_scheduler.dart';
import '../../notifications/notification_gateway.dart';

const _minutesPerDay = 24 * 60;

/// 알림 설정을 저장하고, 바뀐 설정으로 알림을 다시 예약한다.
class SettingsStore {
  SettingsStore({required this._db, required this._scheduler});

  final AppDatabase _db;
  final CheerScheduler _scheduler;

  /// 온보딩을 끝낸다. 이때부터 알림이 예약된다.
  Future<void> finishOnboarding() async {
    await _db
        .into(_db.userSettings)
        .insert(
          UserSettingsCompanion.insert(),
          mode: InsertMode.insertOrIgnore,
        );
    await _scheduler.sync();
  }

  /// 모든 알림의 스타일을 바꾼다.
  Future<void> setAllStyles(CheerStyle style) async {
    await _db
        .update(_db.notificationSettings)
        .write(NotificationSettingsCompanion(style: Value(style)));
    await _scheduler.sync();
  }

  Future<void> setStyle(int id, CheerStyle style) =>
      _update(id, NotificationSettingsCompanion(style: Value(style)));

  Future<void> setEnabled(int id, bool enabled) =>
      _update(id, NotificationSettingsCompanion(enabled: Value(enabled)));

  /// 같은 시간의 알림이 이미 있으면 바꾸지 않고 false를 돌려준다.
  Future<bool> setTime(int id, int minuteOfDay) async {
    final changed = await _db.transaction(() async {
      final alarms = await _alarms();
      if (alarms.any((a) => a.minuteOfDay == minuteOfDay)) return false;
      await _write(
        id,
        NotificationSettingsCompanion(minuteOfDay: Value(minuteOfDay)),
      );
      return true;
    });
    if (changed) await _scheduler.sync();
    return changed;
  }

  /// 시간을 [minutes]분 옮긴다. 다른 알림이 있는 시간은 건너뛴다.
  Future<void> moveTime(int id, int minutes) async {
    await _db.transaction(() async {
      final alarms = await _alarms();
      final taken = {for (final a in alarms) a.minuteOfDay};
      var minute = alarms.singleWhere((a) => a.id == id).minuteOfDay;
      do {
        minute = (minute + minutes) % _minutesPerDay;
      } while (taken.contains(minute));
      await _write(
        id,
        NotificationSettingsCompanion(minuteOfDay: Value(minute)),
      );
    });
    await _scheduler.sync();
  }

  /// 07시~22시 정각 중 다른 알림과 가장 멀리 떨어진 시간에 알림을 추가한다.
  ///
  /// 추가한 알림의 ID를 돌려준다. 이미 [maxAlarms]개면 추가하지 않고 null이다.
  Future<int?> add(CheerStyle style) async {
    final id = await _db.transaction(() async {
      final alarms = await _alarms();
      if (alarms.length >= maxAlarms) return null;
      int distance(int minute) => alarms
          .map((a) => (a.minuteOfDay - minute).abs())
          .map((d) => min(d, _minutesPerDay - d))
          .reduce(min);
      final minute = [for (var hour = 7; hour <= 22; hour++) hour * 60]
          .reduce((a, b) => distance(b) > distance(a) ? b : a);
      return _db
          .into(_db.notificationSettings)
          .insert(
            NotificationSettingsCompanion.insert(
              minuteOfDay: minute,
              style: style,
            ),
          );
    });
    if (id != null) await _scheduler.sync();
    return id;
  }

  /// 알림을 지운다. 마지막 하나는 지우지 않고 false를 돌려준다.
  Future<bool> delete(int id) async {
    final deleted = await _db.transaction(() async {
      if ((await _alarms()).length == 1) return false;
      final count = await (_db.delete(
        _db.notificationSettings,
      )..where((t) => t.id.equals(id))).go();
      return count > 0;
    });
    if (deleted) await _scheduler.sync();
    return deleted;
  }

  /// 지운 알림을 되돌린다.
  Future<void> restore(NotificationSetting alarm) async {
    await _db.into(_db.notificationSettings).insert(alarm);
    await _scheduler.sync();
  }

  Future<List<NotificationSetting>> _alarms() =>
      _db.select(_db.notificationSettings).get();

  Future<void> _write(int id, NotificationSettingsCompanion change) =>
      (_db.update(
        _db.notificationSettings,
      )..where((t) => t.id.equals(id))).write(change);

  Future<void> _update(int id, NotificationSettingsCompanion change) async {
    await _write(id, change);
    await _scheduler.sync();
  }
}

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(
    db: ref.watch(databaseProvider),
    scheduler: ref.watch(cheerSchedulerProvider),
  ),
);

/// 온보딩을 마쳤는지.
final onboardedProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.userSettings)
      .watchSingleOrNull()
      .map((row) => row != null);
});

/// 알림 목록. 이른 시간 순서.
final notificationSettingsProvider = StreamProvider<List<NotificationSetting>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.notificationSettings,
  )..orderBy([(t) => OrderingTerm(expression: t.minuteOfDay)])).watch();
});

/// 기기에서 이 앱의 알림이 켜져 있는지. 앱으로 돌아올 때마다 다시 확인한다.
final notificationsEnabledProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationGatewayProvider).areNotificationsEnabled(),
);
