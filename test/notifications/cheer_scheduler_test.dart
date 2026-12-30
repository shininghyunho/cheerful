import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/data/phrases/phrase_picker.dart';
import 'package:cheerful/notifications/cheer_scheduler.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_notification_gateway.dart';

void main() {
  late AppDatabase db;
  late FakeNotificationGateway gateway;
  late CheerScheduler scheduler;
  late DateTime now;

  final phrases = [
    for (final style in CheerStyle.values)
      for (var i = 0; i < 100; i++)
        CheerPhrase(
          id: '${style.name}-$i',
          style: style,
          times: TimeSlot.values.toSet(),
          text: '문구 $i',
        ),
  ];

  /// 온보딩을 마친 상태로 만들고 모든 알림의 스타일을 정한다.
  Future<void> setStyle(CheerStyle style) async {
    await db
        .into(db.userSettings)
        .insert(
          UserSettingsCompanion.insert(),
          mode: InsertMode.insertOrIgnore,
        );
    await db
        .update(db.notificationSettings)
        .write(NotificationSettingsCompanion(style: Value(style)));
  }

  /// [minute]에 울리는 알림의 설정을 바꾼다.
  Future<void> change(int minute, NotificationSettingsCompanion change) =>
      (db.update(
        db.notificationSettings,
      )..where((t) => t.minuteOfDay.equals(minute))).write(change);

  Future<void> addAlarm(int minute, CheerStyle style) => db
      .into(db.notificationSettings)
      .insert(
        NotificationSettingsCompanion.insert(minuteOfDay: minute, style: style),
      );

  int minuteOf(Cheer c) => c.scheduledAt.hour * 60 + c.scheduledAt.minute;

  Future<List<Cheer>> cheers([CheerStatus? status]) async => [
    for (final c in await db.select(db.cheers).get())
      if (status == null || c.status == status) c,
  ];

  Future<void> expectDeviceMatchesDb() async => expect(gateway.scheduled, {
    for (final c in await cheers(CheerStatus.scheduled)) c.id: c.scheduledAt,
  });

  setUp(() {
    now = DateTime(2026, 12, 30, 12);
    db = AppDatabase(NativeDatabase.memory());
    gateway = FakeNotificationGateway();
    scheduler = CheerScheduler(
      db: db,
      gateway: gateway,
      loadPhrases: () async => phrases,
      now: () => now,
      random: Random(1),
    );
  });
  tearDown(() => db.close());

  test('온보딩 전에는 예약하지 않는다', () async {
    await scheduler.sync();
    expect(await cheers(), isEmpty);
    expect(gateway.scheduled, isEmpty);
  });

  test('알림마다 90개씩, 모두 미래 시각에 30일 안에 겹치지 않는 문구로 예약한다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();

    final all = await cheers(CheerStatus.scheduled);
    for (final minute in [480, 900, 1350]) {
      expect(all.where((c) => minuteOf(c) == minute), hasLength(90));
    }
    expect(all.every((c) => c.scheduledAt.isAfter(now)), isTrue);
    final lastUsedAt = <String, DateTime>{};
    for (final c
        in all..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt))) {
      final last = lastUsedAt[c.phraseId];
      if (last != null) {
        expect(
          c.scheduledAt.difference(last),
          greaterThanOrEqualTo(reuseInterval),
        );
      }
      lastUsedAt[c.phraseId] = c.scheduledAt;
    }
    // 정오에 예약했으므로 오늘 아침은 건너뛰고 오늘 오후부터 시작한다.
    final times = [for (final c in all) c.scheduledAt]..sort();
    expect(times.first, DateTime(2026, 12, 30, 15));
    expect(times.last, DateTime(2027, 3, 30, 8));
    await expectDeviceMatchesDb();
  });

  test('여러 번 겹쳐 불러도 중복 예약하지 않는다', () async {
    await setStyle(CheerStyle.advice);
    await Future.wait([scheduler.sync(), scheduler.sync(), scheduler.sync()]);
    expect(await cheers(), hasLength(270));
  });

  test('시간이 지나면 지난 예약은 sent가 되고 빈 날짜가 채워진다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    now = DateTime(2027, 1, 1, 12);
    await scheduler.sync();

    expect(await cheers(CheerStatus.sent), hasLength(6));
    expect(await cheers(CheerStatus.scheduled), hasLength(270));
    // 늦게 울릴 수 있으므로 sent가 된 알림도 기기에서 취소하지 않는다.
    expect(gateway.scheduled, hasLength(276));
  });

  test('설정을 바꾸면 발송 전 예약만 새 설정으로 바뀐다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    now = DateTime(2026, 12, 30, 16); // 오늘 오후 응원을 받은 뒤
    gateway.scheduled.removeWhere((_, at) => !at.isAfter(now));
    gateway.pending.retainAll(gateway.scheduled.keys);

    await setStyle(CheerStyle.quote);
    await change(
      480,
      const NotificationSettingsCompanion(enabled: Value(false)),
    );
    await change(
      900,
      const NotificationSettingsCompanion(minuteOfDay: Value(18 * 60)),
    );
    await scheduler.sync();

    final sent = (await cheers(CheerStatus.sent)).single;
    expect(sent.phraseId, startsWith('advice'));

    final next = await cheers(CheerStatus.scheduled);
    expect(next.every((c) => c.phraseId.startsWith('quote')), isTrue);
    expect(next.map(minuteOf).toSet(), {18 * 60, 1350});
    // 오늘 오후 응원을 이미 받았어도 새 시간 18:00이 남았으므로 오늘부터 보낸다.
    final afternoons = [
      for (final c in next)
        if (minuteOf(c) == 18 * 60) c.scheduledAt,
    ]..sort();
    expect(afternoons.first, DateTime(2026, 12, 30, 18));
    await expectDeviceMatchesDb();

    // 앱을 다시 열어도 오늘 응원이 더 늘어나지 않는다.
    await scheduler.sync();
    expect(await cheers(CheerStatus.scheduled), hasLength(next.length));
  });

  test('이미 지난 시간으로 바꾸면 내일부터 보낸다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    now = DateTime(2026, 12, 30, 16);
    await change(
      900,
      const NotificationSettingsCompanion(minuteOfDay: Value(14 * 60)),
    );
    await scheduler.sync();

    final afternoons = [
      for (final c in await cheers(CheerStatus.scheduled))
        if (minuteOf(c) == 14 * 60) c.scheduledAt,
    ]..sort();
    expect(afternoons.first, DateTime(2026, 12, 31, 14));
  });

  test('한 알림만 바꾸면 다른 알림의 예약은 그대로다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    Future<Set<Cheer>> others() async => {
      for (final c in await cheers())
        if (minuteOf(c) < 21 * 60) c,
    };
    final before = await others();

    await change(
      1350,
      const NotificationSettingsCompanion(minuteOfDay: Value(21 * 60)),
    );
    await scheduler.sync();

    expect(await others(), before);
    final nights = [
      for (final c in await cheers())
        if (minuteOf(c) >= 21 * 60) c,
    ];
    expect(nights, hasLength(90));
    expect(nights.every((c) => c.scheduledAt.hour == 21), isTrue);
    await expectDeviceMatchesDb();
  });

  test('기기에서 알람이 사라져도 다음 실행 때 다시 등록한다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    gateway.scheduled.clear();
    await scheduler.sync();
    await expectDeviceMatchesDb();
  });

  test('이미 등록된 알림은 다시 등록하지 않는다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    expect(gateway.scheduleCalls, 270);
    await scheduler.sync();
    expect(gateway.scheduleCalls, 270);
  });

  test('설정을 바꿔도 늦어지고 있는 알림은 취소하지 않는다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    now = DateTime(2026, 12, 30, 15, 1);
    await scheduler.sync();
    final late = (await cheers(CheerStatus.sent)).single;
    expect(gateway.scheduled, contains(late.id));
    expect(gateway.scheduled, hasLength(271));
  });

  test('한 번 실패해도 다음 실행은 정상 동작한다', () async {
    var fail = true;
    final flaky = CheerScheduler(
      db: db,
      gateway: gateway,
      loadPhrases: () async => fail ? throw StateError('실패') : phrases,
      now: () => now,
    );
    await setStyle(CheerStyle.advice);
    await expectLater(flaky.sync(), throwsStateError);
    fail = false;
    await flaky.sync();
    expect(await cheers(), hasLength(270));
  });

  test('같은 시간대에 알림이 여러 개여도 각각의 스타일로 예약한다', () async {
    await setStyle(CheerStyle.advice);
    await addAlarm(510, CheerStyle.quote);
    await addAlarm(540, CheerStyle.wakeup);
    await scheduler.sync();

    final all = await cheers(CheerStatus.scheduled);
    expect(all, hasLength(5 * scheduleDays));
    for (final (minute, style) in [
      (480, 'advice'),
      (510, 'quote'),
      (540, 'wakeup'),
    ]) {
      final mine = all.where((c) => minuteOf(c) == minute);
      expect(mine, hasLength(90));
      expect(mine.every((c) => c.phraseId.startsWith(style)), isTrue);
    }
    await expectDeviceMatchesDb();
  });

  for (final (count, days) in [(5, 90), (6, 75), (10, 45)]) {
    test('알림이 $count개면 $days일치를 예약한다', () async {
      await setStyle(CheerStyle.advice);
      for (var i = 3; i < count; i++) {
        await addAlarm(500 + i, CheerStyle.advice);
      }
      await scheduler.sync();

      final all = await cheers(CheerStatus.scheduled);
      expect(all, hasLength(count * days));
      expect(all.length, lessThan(500)); // Android의 알람 개수 제한
      await expectDeviceMatchesDb();
    });
  }

  test('알림을 지우면 그 알림의 예약만 사라지고 받은 응원은 남는다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    now = DateTime(2026, 12, 30, 16);
    await scheduler.sync();
    final before = await cheers();

    await (db.delete(
      db.notificationSettings,
    )..where((t) => t.minuteOfDay.equals(900))).go();
    await scheduler.sync();

    expect(await cheers(), [
      for (final c in before)
        if (c.status == CheerStatus.sent || minuteOf(c) != 900) c,
    ]);
    expect(await cheers(CheerStatus.sent), hasLength(1));
  });

  test('알림 시각이 속한 시간대의 문구를 고른다', () async {
    final tagged = CheerScheduler(
      db: db,
      gateway: gateway,
      loadPhrases: () async => [
        for (final slot in TimeSlot.values)
          CheerPhrase(
            id: slot.name,
            style: CheerStyle.advice,
            times: {slot},
            text: slot.name,
          ),
      ],
      now: () => now,
    );
    await setStyle(CheerStyle.advice);
    const expected = {
      299: 'night', // 04:59
      300: 'morning',
      659: 'morning', // 10:59
      660: 'afternoon',
      1019: 'afternoon', // 16:59
      1020: 'night',
    };
    await db.delete(db.notificationSettings).go();
    for (final minute in expected.keys) {
      await addAlarm(minute, CheerStyle.advice);
    }
    await tagged.sync();
    expect(
      {for (final c in await cheers()) (minuteOf(c), c.phraseId)},
      {for (final MapEntry(:key, :value) in expected.entries) (key, value)},
    );
  });

  test('알림을 하나씩 바꿔도 30일 안에 같은 문구를 예약하지 않는다', () async {
    final real = CheerScheduler(
      db: db,
      gateway: gateway,
      loadPhrases: () async =>
          parsePhrases(File('assets/content/cheers.json').readAsStringSync()),
      now: () => now,
      random: Random(1),
    );
    await setStyle(CheerStyle.comfort);
    await real.sync();
    for (final minute in [480, 900, 1350]) {
      await change(
        minute,
        NotificationSettingsCompanion(minuteOfDay: Value(minute + 30)),
      );
      await real.sync();
    }

    final all = await cheers()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    expect(all, hasLength(270));
    final last = <String, DateTime>{};
    for (final c in all) {
      final before = last[c.phraseId];
      if (before != null) {
        expect(
          c.scheduledAt.difference(before),
          greaterThanOrEqualTo(reuseInterval),
        );
      }
      last[c.phraseId] = c.scheduledAt;
    }
  });

  test('예약하는 동안 여러 번 바꾸면 마지막 설정으로 한 번만 더 예약한다', () async {
    final release = Completer<void>();
    var runs = 0;
    final slow = CheerScheduler(
      db: db,
      gateway: gateway,
      loadPhrases: () async {
        runs++;
        await release.future;
        return phrases;
      },
      now: () => now,
    );
    await setStyle(CheerStyle.advice);
    final syncs = [slow.sync()];
    await pumpEventQueue();
    for (final minute in [510, 540, 570]) {
      await change(
        minute - 30,
        NotificationSettingsCompanion(minuteOfDay: Value(minute)),
      );
      syncs.add(slow.sync());
    }
    release.complete();
    await Future.wait(syncs);
    expect(runs, 2);
    expect((await cheers()).map(minuteOf).toSet(), {570, 900, 1350});
    await expectDeviceMatchesDb();
  });

  test('알림 모드를 바꾸면 남은 알림을 모두 새 모드로 다시 예약한다', () async {
    await setStyle(CheerStyle.comfort);
    await scheduler.sync();
    expect(gateway.modes.values.toSet(), {NotificationMode.sound});
    final ids = gateway.scheduled.keys.toSet();
    final calls = gateway.scheduleCalls;

    await db
        .update(db.userSettings)
        .write(
          const UserSettingsCompanion(
            notificationMode: Value(NotificationMode.silent),
          ),
        );
    await scheduler.sync();

    expect(gateway.scheduled.keys.toSet(), ids);
    expect(gateway.scheduleCalls, calls + ids.length);
    expect(
      {for (final id in ids) gateway.modes[id]},
      {NotificationMode.silent},
    );
    await expectDeviceMatchesDb();
  });

  group('내 문구', () {
    Future<void> setPhrase(int minute, String? phrase) =>
        change(minute, NotificationSettingsCompanion(phrase: Value(phrase)));

    Future<List<Cheer>> at(int minute) async => [
      for (final c in await cheers(CheerStatus.scheduled))
        if (minuteOf(c) == minute) c,
    ];

    setUp(() async {
      await setStyle(CheerStyle.advice);
      await setPhrase(900, '내가 쓴 말');
      await scheduler.sync();
    });

    test('정한 시간에는 내가 쓴 문구가 알림으로 온다', () async {
      final mine = await at(900);
      expect(mine.map((c) => c.customText).toSet(), {'내가 쓴 말'});
      expect({for (final c in mine) gateway.texts[c.id]}, {'내가 쓴 말'});
      expect((await at(480)).map((c) => c.customText).toSet(), {null});
    });

    test('문구를 고치면 남은 알림이 새 문구로 온다', () async {
      await setPhrase(900, '고친 말');
      await scheduler.sync();
      expect({for (final c in await at(900)) gateway.texts[c.id]}, {'고친 말'});
      await expectDeviceMatchesDb();
    });

    test('지운 문구는 더 이상 오지 않고, 받은 응원의 문구는 남는다', () async {
      now = DateTime(2026, 12, 30, 16);
      await (db.delete(
        db.notificationSettings,
      )..where((t) => t.minuteOfDay.equals(900))).go();
      await scheduler.sync();
      expect(await at(900), isEmpty);
      expect([
        for (final c in await cheers(CheerStatus.sent)) c.customText,
      ], contains('내가 쓴 말'));
      // 이미 울린 알림은 기기에 남아 있을 수 있으므로 앞으로의 알림만 본다.
      expect(
        gateway.scheduled.values.where(
          (at) => at.isAfter(now) && at.hour == 15,
        ),
        isEmpty,
      );
    });

    test('바꾼 것이 없으면 다시 예약하지 않는다', () async {
      final calls = gateway.scheduleCalls;
      await scheduler.sync();
      expect(gateway.scheduleCalls, calls);
    });
  });
}
