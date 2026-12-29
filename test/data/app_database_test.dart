import 'dart:io';

import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final scheduledAt = DateTime(2026, 12, 30, 8);

Future<int> insertCheer(AppDatabase db) => db
    .into(db.cheers)
    .insert(
      CheersCompanion.insert(
        phraseId: 'advice-001',
        slot: TimeSlot.morning,
        scheduledAt: scheduledAt,
      ),
    );

XpGrantsCompanion grant(int cheerId) => XpGrantsCompanion.insert(
  cheerId: cheerId,
  amount: 10,
  grantedAt: scheduledAt,
);

Matcher failsWith(String message) =>
    throwsA(predicate((e) => e.toString().contains(message), message));

void main() {
  group('메모리 DB', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('처음 만들면 알림 기본값 3개가 있고 스타일은 정해지지 않았다', () async {
      final rows = await db.select(db.notificationSettings).get();
      expect(
        {for (final r in rows) r.slot: r.minuteOfDay},
        {TimeSlot.morning: 480, TimeSlot.afternoon: 900, TimeSlot.night: 1350},
      );
      expect(rows.every((r) => r.enabled), isTrue);
      expect(await db.select(db.userSettings).getSingleOrNull(), isNull);
    });

    test('응원은 scheduled 상태로 저장된다', () async {
      await insertCheer(db);
      final cheer = await db.select(db.cheers).getSingle();
      expect(cheer.status, CheerStatus.scheduled);
      expect(cheer.scheduledAt, scheduledAt);
    });

    test('문구별로 가장 늦은 예약 시각을 상태와 관계없이 구한다', () async {
      final later = scheduledAt.add(const Duration(days: 40));
      await insertCheer(db);
      await db
          .into(db.cheers)
          .insert(
            CheersCompanion.insert(
              phraseId: 'advice-001',
              slot: TimeSlot.morning,
              scheduledAt: later,
              status: const Value(CheerStatus.sent),
            ),
          );
      expect(await db.lastUsedAtByPhrase(), {'advice-001': later});
    });

    test('같은 응원에는 경험치를 두 번 지급할 수 없다', () async {
      final id = await insertCheer(db);
      await db.into(db.xpGrants).insert(grant(id));
      await expectLater(
        db.into(db.xpGrants).insert(grant(id)),
        failsWith('UNIQUE constraint failed'),
      );
      expect(await db.select(db.xpGrants).get(), hasLength(1));
    });

    test('없는 응원에는 반응과 경험치를 저장할 수 없다', () async {
      await expectLater(
        db
            .into(db.reactions)
            .insert(ReactionsCompanion.insert(cheerId: const Value(999))),
        failsWith('FOREIGN KEY constraint failed'),
      );
      await expectLater(
        db.into(db.xpGrants).insert(grant(999)),
        failsWith('FOREIGN KEY constraint failed'),
      );
    });

    test('스타일을 다시 저장하면 기존 행이 바뀐다', () async {
      for (final style in [CheerStyle.advice, CheerStyle.quote]) {
        await db
            .into(db.userSettings)
            .insertOnConflictUpdate(UserSettingsCompanion.insert(style: style));
      }
      expect(
        (await db.select(db.userSettings).getSingle()).style,
        CheerStyle.quote,
      );
    });

    test('사용자 설정은 한 행만 저장할 수 있다', () async {
      await expectLater(
        db
            .into(db.userSettings)
            .insert(
              UserSettingsCompanion.insert(
                id: const Value(2),
                style: CheerStyle.advice,
              ),
            ),
        failsWith('CHECK constraint failed'),
      );
    });

    test('알림 시간은 하루 범위를 벗어날 수 없다', () async {
      await expectLater(
        db
            .update(db.notificationSettings)
            .write(
              const NotificationSettingsCompanion(minuteOfDay: Value(1440)),
            ),
        failsWith('CHECK constraint failed'),
      );
    });
  });

  test('DB를 닫았다가 다시 열어도 데이터가 유지된다', () async {
    final dir = await Directory.systemTemp.createTemp('cheerful_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    await first
        .into(first.userSettings)
        .insert(UserSettingsCompanion.insert(style: CheerStyle.comfort));
    await (first.update(first.notificationSettings)
          ..where((t) => t.slot.equalsValue(TimeSlot.night)))
        .write(const NotificationSettingsCompanion(enabled: Value(false)));
    final id = await insertCheer(first);
    await first
        .into(first.reactions)
        .insert(
          ReactionsCompanion.insert(
            cheerId: Value(id),
            liked: const Value(true),
            reply: const Value('고마워'),
          ),
        );
    await first.into(first.xpGrants).insert(grant(id));
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(
      (await second.select(second.userSettings).getSingle()).style,
      CheerStyle.comfort,
    );
    final slots = await second.select(second.notificationSettings).get();
    expect(slots, hasLength(3));
    expect(slots.singleWhere((s) => !s.enabled).slot, TimeSlot.night);
    final reaction = await second.select(second.reactions).getSingle();
    expect((reaction.liked, reaction.reply), (true, '고마워'));
    expect((await second.select(second.xpGrants).getSingle()).cheerId, id);
  });

  test('예전 버전에서 올리면 스타일과 앞으로의 예약만 지우고 기록은 남긴다', () async {
    final dir = await Directory.systemTemp.createTemp('cheerful_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    // 테이블 구조는 버전 1과 같으므로 값과 버전 번호만 예전으로 되돌린다.
    final old = AppDatabase(NativeDatabase(file));
    await old.customStatement(
      "INSERT INTO user_settings (id, style) VALUES (1, 'work')",
    );
    await old
        .update(old.notificationSettings)
        .write(const NotificationSettingsCompanion(minuteOfDay: Value(600)));
    Future<int> insertAt(Duration fromNow) => old
        .into(old.cheers)
        .insert(
          CheersCompanion.insert(
            phraseId: 'work-001',
            slot: TimeSlot.morning,
            scheduledAt: DateTime.now().add(fromNow),
          ),
        );
    // 앱을 열지 않아 아직 scheduled인 응원도 예약 시각이 지났으면 받은 것이다.
    final received = await insertAt(const Duration(hours: -1));
    await insertAt(const Duration(hours: 1));
    await old
        .into(old.reactions)
        .insert(ReactionsCompanion.insert(cheerId: Value(received)));
    await old.into(old.xpGrants).insert(grant(received));
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(
      await upgraded.select(upgraded.userSettings).getSingleOrNull(),
      isNull,
    );
    expect((await upgraded.select(upgraded.cheers).getSingle()).id, received);
    expect(await upgraded.select(upgraded.reactions).get(), hasLength(1));
    expect(await upgraded.select(upgraded.xpGrants).get(), hasLength(1));
    final slots = await upgraded.select(upgraded.notificationSettings).get();
    expect(slots.every((s) => s.minuteOfDay == 600), isTrue);
  });
}
