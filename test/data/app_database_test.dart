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
      CheersCompanion.insert(phraseId: 'advice-001', scheduledAt: scheduledAt),
    );

XpGrantsCompanion grant(int cheerId, [XpKind kind = XpKind.reply]) =>
    XpGrantsCompanion.insert(
      cheerId: cheerId,
      kind: kind,
      amount: kind.amount,
      grantedAt: scheduledAt,
    );

Matcher failsWith(String message) =>
    throwsA(predicate((e) => e.toString().contains(message), message));

void main() {
  group('메모리 DB', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('처음 만들면 알림 기본값 3개가 있고 온보딩 전이다', () async {
      final rows = await db.select(db.notificationSettings).get();
      expect([for (final r in rows) r.minuteOfDay], [480, 900, 1350]);
      expect(rows.every((r) => r.enabled), isTrue);
      expect(await db.select(db.userSettings).getSingleOrNull(), isNull);
    });

    test('응원은 scheduled 상태로 저장된다', () async {
      await insertCheer(db);
      final cheer = await db.select(db.cheers).getSingle();
      expect(cheer.status, CheerStatus.scheduled);
      expect(cheer.scheduledAt, scheduledAt);
    });

    test('문구별 예약 시각을 상태와 관계없이 구하고 오래된 것은 뺀다', () async {
      final later = scheduledAt.add(const Duration(days: 40));
      await insertCheer(db);
      await db
          .into(db.cheers)
          .insert(
            CheersCompanion.insert(
              phraseId: 'advice-001',
              scheduledAt: later,
              status: const Value(CheerStatus.sent),
            ),
          );
      expect(await db.usedAtByPhrase(scheduledAt), {
        'advice-001': [scheduledAt, later],
      });
      expect(await db.usedAtByPhrase(later), {
        'advice-001': [later],
      });
    });

    test('같은 응원에는 같은 종류의 경험치를 두 번 지급할 수 없다', () async {
      final id = await insertCheer(db);
      await db.into(db.xpGrants).insert(grant(id));
      await expectLater(
        db.into(db.xpGrants).insert(grant(id)),
        failsWith('UNIQUE constraint failed'),
      );
      await db.into(db.xpGrants).insert(grant(id, XpKind.heart));
      expect(await db.select(db.xpGrants).get(), hasLength(2));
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

    test('사용자 설정은 한 행만 저장할 수 있다', () async {
      await expectLater(
        db
            .into(db.userSettings)
            .insert(UserSettingsCompanion.insert(id: const Value(2))),
        failsWith('CHECK constraint failed'),
      );
    });

    test('같은 시간의 알림은 두 개 저장할 수 없다', () async {
      await expectLater(
        db
            .into(db.notificationSettings)
            .insert(
              NotificationSettingsCompanion.insert(
                minuteOfDay: 480,
                style: CheerStyle.quote,
              ),
            ),
        failsWith('UNIQUE constraint failed'),
      );
    });

    test('알림 시간은 하루 범위를 벗어날 수 없다', () async {
      await expectLater(
        (db.update(
          db.notificationSettings,
        )..where((t) => t.minuteOfDay.equals(480))).write(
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
    await first.into(first.userSettings).insert(UserSettingsCompanion.insert());
    await (first.update(first.notificationSettings)
          ..where((t) => t.minuteOfDay.equals(1350)))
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
    expect(await second.select(second.userSettings).get(), hasLength(1));
    final slots = await second.select(second.notificationSettings).get();
    expect(slots, hasLength(3));
    expect(slots.singleWhere((s) => !s.enabled).minuteOfDay, 1350);
    final reaction = await second.select(second.reactions).getSingle();
    expect((reaction.liked, reaction.reply), (true, '고마워'));
    expect((await second.select(second.xpGrants).getSingle()).cheerId, id);
  });

  group('예전 버전에서 올리기', () {
    /// 버전 1과 2의 테이블 구조. 두 버전의 구조는 같다.
    const oldTables = """
CREATE TABLE user_settings (id INTEGER NOT NULL CHECK(id = 1), style TEXT NOT NULL, PRIMARY KEY (id));
CREATE TABLE notification_settings (slot TEXT NOT NULL, minute_of_day INTEGER NOT NULL CHECK(minute_of_day BETWEEN 0 AND 1439), enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)), PRIMARY KEY (slot));
CREATE TABLE cheers (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, phrase_id TEXT NOT NULL, slot TEXT NOT NULL, scheduled_at INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'scheduled');
CREATE TABLE reactions (cheer_id INTEGER NOT NULL REFERENCES cheers (id), liked INTEGER NOT NULL DEFAULT 0 CHECK (liked IN (0, 1)), reply TEXT NULL, PRIMARY KEY (cheer_id));
CREATE TABLE xp_grants (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, cheer_id INTEGER NOT NULL UNIQUE REFERENCES cheers (id), amount INTEGER NOT NULL, granted_at INTEGER NOT NULL);
CREATE INDEX cheers_status_scheduled_at ON cheers (status, scheduled_at);
""";

    /// [version]의 DB에 [data]를 넣고 지금 버전으로 연다.
    AppDatabase openOld(int version, String data) {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(oldTables)
            ..execute(data)
            ..execute('PRAGMA user_version = $version'),
        ),
      );
      addTearDown(db.close);
      return db;
    }

    Future<List<(int, CheerStyle, bool)>> alarmsOf(AppDatabase db) async => [
      for (final a in await (db.select(
        db.notificationSettings,
      )..orderBy([(t) => OrderingTerm(expression: t.minuteOfDay)])).get())
        (a.minuteOfDay, a.style, a.enabled),
    ];

    int secondsFromNow(int hours) =>
        DateTime.now().add(Duration(hours: hours)).millisecondsSinceEpoch ~/
        1000;

    test('버전 2의 알림 시간, 켜짐, 스타일, 기록이 그대로 옮겨진다', () async {
      final db = openOld(2, """
INSERT INTO user_settings VALUES (1, 'quote');
INSERT INTO notification_settings VALUES ('morning', 560, 1), ('afternoon', 900, 0), ('night', 1350, 1);
INSERT INTO cheers VALUES (7, 'quote-001', 'morning', ${secondsFromNow(-1)}, 'sent'), (8, 'quote-002', 'night', ${secondsFromNow(1)}, 'scheduled');
INSERT INTO reactions VALUES (7, 1, '고마워');
INSERT INTO xp_grants VALUES (1, 7, 10, 0);
""");
      expect(await alarmsOf(db), [
        (560, CheerStyle.quote, true),
        (900, CheerStyle.quote, false),
        (1350, CheerStyle.quote, true),
      ]);
      expect(await db.select(db.userSettings).get(), hasLength(1));
      expect(
        [for (final c in await db.select(db.cheers).get()) (c.id, c.phraseId)],
        [(7, 'quote-001'), (8, 'quote-002')],
      );
      expect((await db.select(db.reactions).getSingle()).reply, '고마워');
      expect((await db.select(db.xpGrants).getSingle()).cheerId, 7);
    });

    test('버전 2에서 시간이 같던 알림은 켜진 것 하나만 남는다', () async {
      final db = openOld(2, """
INSERT INTO user_settings VALUES (1, 'advice');
INSERT INTO notification_settings VALUES ('morning', 600, 0), ('afternoon', 600, 1), ('night', 1350, 1);
""");
      expect(await alarmsOf(db), [
        (600, CheerStyle.advice, true),
        (1350, CheerStyle.advice, true),
      ]);
    });

    test('버전 2에서 온보딩 전이었으면 온보딩 전으로 남는다', () async {
      final db = openOld(
        2,
        "INSERT INTO notification_settings VALUES ('morning', 480, 1);",
      );
      expect(await db.select(db.userSettings).get(), isEmpty);
      expect(await alarmsOf(db), hasLength(1));
    });

    test('버전 2에서 온보딩을 마쳤으면 알림 모드는 소리다', () async {
      final db = openOld(2, "INSERT INTO user_settings VALUES (1, 'quote');");
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.notificationMode, NotificationMode.sound);
    });

    test('버전 3에서 올리면 설정을 남기고 알림 모드는 소리다', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE user_settings (id INTEGER NOT NULL CHECK(id = 1), PRIMARY KEY (id))',
            )
            ..execute('INSERT INTO user_settings VALUES (1)')
            ..execute(
              'CREATE TABLE notification_settings (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, minute_of_day INTEGER NOT NULL UNIQUE, style TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1)',
            )
            ..execute(
              'CREATE TABLE cheers (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, phrase_id TEXT NOT NULL, scheduled_at INTEGER NOT NULL, status TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE xp_grants (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, cheer_id INTEGER NOT NULL UNIQUE REFERENCES cheers (id), amount INTEGER NOT NULL, granted_at INTEGER NOT NULL)',
            )
            ..execute('PRAGMA user_version = 3'),
        ),
      );
      addTearDown(db.close);
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.notificationMode, NotificationMode.sound);
    });

    test('버전 4에서 올리면 알림과 기록을 남기고 내 문구는 비어 있다', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE notification_settings (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, minute_of_day INTEGER NOT NULL UNIQUE, style TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1)',
            )
            ..execute(
              'CREATE TABLE cheers (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, phrase_id TEXT NOT NULL, scheduled_at INTEGER NOT NULL, status TEXT NOT NULL)',
            )
            ..execute(
              "INSERT INTO notification_settings VALUES (1, 600, 'quote', 1)",
            )
            ..execute("INSERT INTO cheers VALUES (7, 'quote-001', 0, 'sent')")
            ..execute(
              'CREATE TABLE xp_grants (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, cheer_id INTEGER NOT NULL UNIQUE REFERENCES cheers (id), amount INTEGER NOT NULL, granted_at INTEGER NOT NULL)',
            )
            ..execute('PRAGMA user_version = 4'),
        ),
      );
      addTearDown(db.close);
      final alarm = await db.select(db.notificationSettings).getSingle();
      expect((alarm.minuteOfDay, alarm.phrase), (600, null));
      final cheer = await db.select(db.cheers).getSingle();
      expect((cheer.phraseId, cheer.customText), ('quote-001', null));
    });

    test('버전 5까지 지급한 경험치는 남고 답장 점수로 본다', () async {
      final db = openOld(2, """
INSERT INTO user_settings VALUES (1, 'quote');
INSERT INTO cheers VALUES (7, 'quote-001', 'morning', 0, 'sent');
INSERT INTO xp_grants VALUES (1, 7, 10, 0);
""");
      final old = await db.select(db.xpGrants).getSingle();
      expect((old.cheerId, old.kind, old.amount), (7, XpKind.reply, 10));

      await db.into(db.xpGrants).insert(grant(7, XpKind.heart));
      await expectLater(
        db.into(db.xpGrants).insert(grant(7)),
        failsWith('UNIQUE constraint failed'),
      );
      await expectLater(
        db.into(db.xpGrants).insert(grant(999)),
        failsWith('FOREIGN KEY constraint failed'),
      );
    });

    test('버전 1이면 온보딩과 앞으로의 예약을 지우고 기록은 남긴다', () async {
      // 앱을 열지 않아 아직 scheduled인 응원도 예약 시각이 지났으면 받은 것이다.
      final db = openOld(1, """
INSERT INTO user_settings VALUES (1, 'work');
INSERT INTO notification_settings VALUES ('morning', 600, 1);
INSERT INTO cheers VALUES (1, 'work-001', 'morning', ${secondsFromNow(-1)}, 'scheduled'), (2, 'work-002', 'morning', ${secondsFromNow(1)}, 'scheduled');
INSERT INTO reactions VALUES (1, 1, NULL);
INSERT INTO xp_grants VALUES (1, 1, 10, 0);
""");
      expect(await db.select(db.userSettings).get(), isEmpty);
      expect((await db.select(db.cheers).getSingle()).id, 1);
      expect(await db.select(db.reactions).get(), hasLength(1));
      expect(await db.select(db.xpGrants).get(), hasLength(1));
      expect(await alarmsOf(db), [(600, CheerStyle.comfort, true)]);
    });
  });
}
