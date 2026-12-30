import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../notifications/cheer_scheduler.dart';
import '../../notifications/notification_gateway.dart';

const _minutesPerDay = 24 * 60;

/// 알림 설정을 마지막으로 바꾼 뒤 알림을 다시 예약할 때까지 기다리는 시간.
const syncDelay = Duration(seconds: 1);

/// 직접 쓰는 문구의 최대 글자 수.
const maxPhraseLength = 50;

/// 07시~22시 정각 중 다른 알림과 가장 멀리 떨어진 시간.
int suggestMinute(List<NotificationSetting> alarms) {
  int distance(int minute) => alarms
      .map((a) => (a.minuteOfDay - minute).abs())
      .map((d) => min(d, _minutesPerDay - d))
      .fold(_minutesPerDay, min);
  return [for (var hour = 7; hour <= 22; hour++) hour * 60]
      .reduce((a, b) => distance(b) > distance(a) ? b : a);
}

/// [minute]에서 [step]분씩 옮겨 [taken]에 없는 첫 시간.
int nextFreeMinute(int minute, int step, Set<int> taken) {
  var next = minute;
  do {
    next = (next + step) % _minutesPerDay;
  } while (taken.contains(next));
  return next;
}

/// 알림 설정을 저장하고, 바뀐 설정으로 알림을 다시 예약한다.
class SettingsStore {
  SettingsStore({required this._db, required this._scheduler});

  final AppDatabase _db;
  final CheerScheduler _scheduler;
  Timer? _syncTimer;

  void dispose() => _syncTimer?.cancel();

  /// 알림 수백 개를 다시 예약하는 일은 오래 걸린다. 화면이 기다리지 않게 하고,
  /// 연달아 바꾸면 마지막에 한 번만 예약한다. 그 전에 앱이 종료되면 다음에 앱을
  /// 열 때 예약한다.
  void _syncLater() {
    _syncTimer?.cancel();
    _syncTimer = Timer(syncDelay, _scheduler.sync);
  }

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

  Future<void> setNotificationMode(NotificationMode mode) async {
    await _db
        .update(_db.userSettings)
        .write(UserSettingsCompanion(notificationMode: Value(mode)));
    _syncLater();
  }

  /// 모든 알림의 스타일을 바꾼다.
  Future<void> setAllStyles(CheerStyle style) async {
    await _db
        .update(_db.notificationSettings)
        .write(NotificationSettingsCompanion(style: Value(style)));
    _syncLater();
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
    if (changed) _syncLater();
    return changed;
  }

  /// 시간을 [minutes]분 옮긴다. 다른 알림이 있는 시간은 건너뛴다.
  Future<void> moveTime(int id, int minutes) async {
    await _db.transaction(() async {
      final alarms = await _alarms();
      final taken = {for (final a in alarms) a.minuteOfDay};
      final minute = nextFreeMinute(
        alarms.singleWhere((a) => a.id == id).minuteOfDay,
        minutes,
        taken,
      );
      await _write(
        id,
        NotificationSettingsCompanion(minuteOfDay: Value(minute)),
      );
    });
    _syncLater();
  }

  /// 07시~22시 정각 중 다른 알림과 가장 멀리 떨어진 시간에 알림을 추가한다.
  ///
  /// 추가한 알림의 ID를 돌려준다. 이미 [maxAlarms]개면 추가하지 않고 null이다.
  Future<int?> add(CheerStyle style) async {
    final id = await _db.transaction(() async {
      final alarms = await _alarms();
      if (alarms.length >= maxAlarms) return null;
      return _db
          .into(_db.notificationSettings)
          .insert(
            NotificationSettingsCompanion.insert(
              minuteOfDay: suggestMinute(alarms),
              style: style,
            ),
          );
    });
    if (id != null) _syncLater();
    return id;
  }

  /// 직접 쓴 문구의 알림을 추가하거나, [id]가 있으면 고친다.
  ///
  /// 다른 알림이 있는 시간이거나, 추가할 때 이미 [maxAlarms]개면 저장하지 않고
  /// false를 돌려준다.
  Future<bool> savePhrase({
    int? id,
    required String phrase,
    required int minuteOfDay,
  }) async {
    final saved = await _db.transaction(() async {
      final alarms = await _alarms();
      if (alarms.any((a) => a.id != id && a.minuteOfDay == minuteOfDay) ||
          (id == null && alarms.length >= maxAlarms)) {
        return false;
      }
      if (id == null) {
        await _db
            .into(_db.notificationSettings)
            .insert(
              NotificationSettingsCompanion.insert(
                minuteOfDay: minuteOfDay,
                style: CheerStyle.comfort, // 문구가 있으면 쓰지 않는다.
                phrase: Value(phrase),
              ),
            );
      } else {
        await _write(
          id,
          NotificationSettingsCompanion(
            minuteOfDay: Value(minuteOfDay),
            phrase: Value(phrase),
          ),
        );
      }
      return true;
    });
    if (saved) _syncLater();
    return saved;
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
    if (deleted) _syncLater();
    return deleted;
  }

  /// 지운 알림을 되돌린다. 그사이 알림이 [maxAlarms]개가 되었거나 같은 시간의
  /// 알림이 생겼으면 되돌리지 않고 false를 돌려준다.
  Future<bool> restore(NotificationSetting alarm) async {
    final restored = await _db.transaction(() async {
      final alarms = await _alarms();
      if (alarms.length >= maxAlarms ||
          alarms.any((a) => a.minuteOfDay == alarm.minuteOfDay)) {
        return false;
      }
      await _db.into(_db.notificationSettings).insert(alarm);
      return true;
    });
    if (restored) _syncLater();
    return restored;
  }

  Future<List<NotificationSetting>> _alarms() =>
      _db.select(_db.notificationSettings).get();

  Future<void> _write(int id, NotificationSettingsCompanion change) =>
      (_db.update(
        _db.notificationSettings,
      )..where((t) => t.id.equals(id))).write(change);

  Future<void> _update(int id, NotificationSettingsCompanion change) async {
    await _write(id, change);
    _syncLater();
  }
}

final settingsStoreProvider = Provider<SettingsStore>((ref) {
  final store = SettingsStore(
    db: ref.watch(databaseProvider),
    scheduler: ref.watch(cheerSchedulerProvider),
  );
  ref.onDispose(store.dispose);
  return store;
});

/// 온보딩을 마쳤는지.
final onboardedProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.userSettings)
      .watchSingleOrNull()
      .map((row) => row != null);
});

final notificationModeProvider = StreamProvider<NotificationMode>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.userSettings)
      .watchSingleOrNull()
      .map((row) => row?.notificationMode ?? NotificationMode.sound);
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
