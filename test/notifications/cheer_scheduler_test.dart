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

  Future<void> setStyle(CheerStyle style) => db
      .into(db.userSettings)
      .insertOnConflictUpdate(UserSettingsCompanion.insert(style: style));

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

  test('시간대별로 90개씩, 모두 미래 시각에 30일 안에 겹치지 않는 문구로 예약한다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();

    final all = await cheers(CheerStatus.scheduled);
    for (final slot in TimeSlot.values) {
      expect(all.where((c) => c.slot == slot), hasLength(90));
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
    await (db.update(db.notificationSettings)
          ..where((t) => t.slot.equalsValue(TimeSlot.morning)))
        .write(const NotificationSettingsCompanion(enabled: Value(false)));
    await (db.update(
      db.notificationSettings,
    )..where((t) => t.slot.equalsValue(TimeSlot.afternoon))).write(
      const NotificationSettingsCompanion(minuteOfDay: Value(18 * 60)),
    );
    await scheduler.reschedule();

    final sent = (await cheers(CheerStatus.sent)).single;
    expect(sent.phraseId, startsWith('advice'));

    final next = await cheers(CheerStatus.scheduled);
    expect(next.every((c) => c.phraseId.startsWith('quote')), isTrue);
    expect(next.any((c) => c.slot == TimeSlot.morning), isFalse);
    // 오늘 오후 응원을 이미 받았어도 새 시간 18:00이 남았으므로 오늘부터 보낸다.
    final afternoons = [
      for (final c in next)
        if (c.slot == TimeSlot.afternoon) c.scheduledAt,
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
    await (db.update(
      db.notificationSettings,
    )..where((t) => t.slot.equalsValue(TimeSlot.afternoon))).write(
      const NotificationSettingsCompanion(minuteOfDay: Value(14 * 60)),
    );
    await scheduler.reschedule(slot: TimeSlot.afternoon);

    final afternoons = [
      for (final c in await cheers(CheerStatus.scheduled))
        if (c.slot == TimeSlot.afternoon) c.scheduledAt,
    ]..sort();
    expect(afternoons.first, DateTime(2026, 12, 31, 14));
  });

  test('한 시간대만 바꾸면 다른 시간대의 예약은 그대로다', () async {
    await setStyle(CheerStyle.advice);
    await scheduler.sync();
    Future<Set<Cheer>> others() async => {
      for (final c in await cheers())
        if (c.slot != TimeSlot.night) c,
    };
    final before = await others();

    await (db.update(
      db.notificationSettings,
    )..where((t) => t.slot.equalsValue(TimeSlot.night))).write(
      const NotificationSettingsCompanion(minuteOfDay: Value(21 * 60)),
    );
    await scheduler.reschedule(slot: TimeSlot.night);

    expect(await others(), before);
    final nights = [
      for (final c in await cheers())
        if (c.slot == TimeSlot.night) c,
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
    await scheduler.reschedule();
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
}
