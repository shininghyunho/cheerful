import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/features/settings/settings_store.dart';
import 'package:cheerful/notifications/cheer_scheduler.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_notification_gateway.dart';

void main() {
  late AppDatabase db;
  late SettingsStore store;
  late int syncs;
  setUp(() {
    syncs = 0;
    db = AppDatabase(NativeDatabase.memory());
    store = SettingsStore(
      db: db,
      scheduler: CheerScheduler(
        db: db,
        gateway: FakeNotificationGateway(),
        loadPhrases: () async {
          syncs++;
          return [];
        },
      ),
    );
  });
  tearDown(() {
    store.dispose();
    return db.close();
  });

  Future<List<NotificationSetting>> alarms() =>
      db.select(db.notificationSettings).get();
  Future<List<int>> minutes() async =>
      [for (final a in await alarms()) a.minuteOfDay]..sort();
  Future<int> idAt(int minute) async =>
      (await alarms()).singleWhere((a) => a.minuteOfDay == minute).id;

  test('추가하면 다른 알림과 가장 먼 정각에 생기고, 10개를 넘지 않는다', () async {
    final id = await store.add(CheerStyle.quote);
    final added = (await alarms()).singleWhere((a) => a.id == id);
    // 15:00과 22:30 사이에서 가장 먼 정각
    expect(
      (added.minuteOfDay, added.style, added.enabled),
      (19 * 60, CheerStyle.quote, true),
    );
    expect(await store.add(CheerStyle.quote), isNotNull);
    expect(await minutes(), [480, 660, 900, 1140, 1350]);
    for (var i = 0; i < 5; i++) {
      expect(await store.add(CheerStyle.quote), isNotNull);
    }
    expect(await store.add(CheerStyle.quote), isNull);
    expect((await minutes()).toSet(), hasLength(10));
  });

  test('추가 버튼을 빠르게 여러 번 눌러도 10개를 넘지 않는다', () async {
    await Future.wait([
      for (var i = 0; i < 9; i++) store.add(CheerStyle.quote),
    ]);
    expect((await minutes()).toSet(), hasLength(10));
  });

  test('알림 모드는 소리로 시작하고 바꾸면 저장한다', () async {
    Future<NotificationMode> mode() async =>
        (await db.select(db.userSettings).getSingle()).notificationMode;
    await db.into(db.userSettings).insert(UserSettingsCompanion.insert());
    expect(await mode(), NotificationMode.sound);
    await store.setNotificationMode(NotificationMode.vibrate);
    expect(await mode(), NotificationMode.vibrate);
  });

  test('마지막 알림 하나는 지울 수 없다', () async {
    expect(await store.delete(await idAt(480)), isTrue);
    expect(await store.delete(await idAt(900)), isTrue);
    expect(await store.delete(await idAt(1350)), isFalse);
    expect(await minutes(), [1350]);
  });

  test('지운 알림을 되돌리면 시간, 스타일, 켜짐이 그대로 돌아온다', () async {
    final id = await idAt(900);
    await store.setStyle(id, CheerStyle.wakeup);
    await store.setEnabled(id, false);
    final before = await alarms();
    await store.delete(id);
    expect(await store.restore(before.singleWhere((a) => a.id == id)), isTrue);
    expect(await alarms(), before);
  });

  test('되돌리기 전에 10개가 찼으면 되돌리지 않는다', () async {
    final deleted = (await alarms()).singleWhere((a) => a.minuteOfDay == 900);
    await store.delete(deleted.id);
    for (var i = 0; i < 8; i++) {
      await store.add(CheerStyle.quote);
    }
    final before = await alarms();
    expect(before, hasLength(10));
    expect(await store.restore(deleted), isFalse);
    expect(await alarms(), before);
  });

  test('되돌릴 시간에 다른 알림이 있으면 되돌리지 않는다', () async {
    final deleted = (await alarms()).singleWhere((a) => a.minuteOfDay == 900);
    await store.delete(deleted.id);
    await store.setTime(await idAt(480), 900);
    expect(await store.restore(deleted), isFalse);
    expect(await minutes(), [900, 1350]);
  });

  test('스타일은 고른 알림만 바뀐다', () async {
    await store.setAllStyles(CheerStyle.advice);
    await store.setStyle(await idAt(900), CheerStyle.quote);
    expect(
      {for (final a in await alarms()) a.minuteOfDay: a.style},
      {480: CheerStyle.advice, 900: CheerStyle.quote, 1350: CheerStyle.advice},
    );
  });

  test('시간을 옮길 때 다른 알림이 있는 시간은 건너뛴다', () async {
    final id = await idAt(900);
    expect(await store.setTime(id, 510), isTrue);
    await store.moveTime(id, -30);
    expect(await minutes(), [450, 480, 1350]);
  });

  test('시간을 옮기면 자정을 넘어 이어진다', () async {
    final id = await idAt(480);
    await store.setTime(id, 0);
    await store.moveTime(id, -30);
    expect(await minutes(), [900, 1350, 1410]);
    await store.moveTime(id, 30);
    expect(await minutes(), [0, 900, 1350]);
  });

  test('이미 알림이 있는 시간으로는 바꿀 수 없다', () async {
    expect(await store.setTime(await idAt(480), 900), isFalse);
    expect(await minutes(), [480, 900, 1350]);
  });

  test('시간을 연달아 바꾸면 마지막으로 바꾼 뒤에 한 번만 다시 예약한다', () async {
    final id = await idAt(480);
    for (var i = 0; i < 5; i++) {
      await store.moveTime(id, 30);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(syncs, 0);
    await Future<void>.delayed(syncDelay);
    expect(syncs, 1);
  });

  group('내 문구', () {
    Future<List<(int, String)>> mine() async => [
      for (final a in await db.select(db.notificationSettings).get())
        if (a.phrase case final phrase?) (a.minuteOfDay, phrase),
    ];

    Future<int> idOfPhrase() async =>
        (await db.select(db.notificationSettings).get())
            .singleWhere((a) => a.phrase != null)
            .id;

    test('추가하고 고친다', () async {
      expect(await store.savePhrase(phrase: '처음', minuteOfDay: 600), isTrue);
      expect(await mine(), [(600, '처음')]);

      final id = await idOfPhrase();
      expect(
        await store.savePhrase(id: id, phrase: '고침', minuteOfDay: 600),
        isTrue,
      );
      expect(await mine(), [(600, '고침')]);
    });

    test('다른 알림이 있는 시간에는 저장하지 않는다', () async {
      expect(await store.savePhrase(phrase: '겹침', minuteOfDay: 480), isFalse);
      expect(await mine(), isEmpty);
    });

    test('알림이 10개면 추가하지 않고, 있는 문구는 고칠 수 있다', () async {
      await store.savePhrase(phrase: '내 말', minuteOfDay: 600);
      for (var i = 0; i < 6; i++) {
        expect(await store.add(CheerStyle.quote), isNotNull);
      }
      expect(await store.savePhrase(phrase: '열한 번째', minuteOfDay: 1), isFalse);
      expect(
        await store.savePhrase(
          id: await idOfPhrase(),
          phrase: '고침',
          minuteOfDay: 601,
        ),
        isTrue,
      );
      expect(await mine(), [(601, '고침')]);
    });
  });
}
