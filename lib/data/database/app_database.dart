import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'enums.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [UserSettings, NotificationSettings, Cheers, Reactions, XpGrants],
)
class AppDatabase extends _$AppDatabase {
  /// [executor]를 넘기지 않으면 기기에 저장되는 DB 파일을 연다.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'cheerful'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await batch((b) {
        b.insertAll(notificationSettings, [
          for (final minute in const [8 * 60, 15 * 60, 22 * 60 + 30])
            NotificationSettingsCompanion.insert(
              minuteOfDay: minute,
              style: CheerStyle.comfort, // 온보딩에서 고른 스타일로 바뀐다.
            ),
        ]);
      });
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // 응원 스타일이 바뀌어 예전 선택을 쓸 수 없다. 설정을 지워 온보딩에서
        // 다시 고르게 하고, 아직 보내지 않은 예전 문구의 예약도 지운다.
        await delete(userSettings).go();
        await (delete(
          cheers,
        )..where((t) => t.scheduledAt.isBiggerThanValue(DateTime.now()))).go();
      }
      if (from < 3) {
        // 시간대마다 하나이던 알림을 개수 제한 없이 저장하고, 하나뿐이던 스타일을
        // 알림마다 저장한다.
        await customStatement(
          'ALTER TABLE notification_settings RENAME TO old_settings',
        );
        await m.createTable(notificationSettings);
        // 예전에는 같은 시간의 알림을 만들 수 있었다. 켜진 쪽을 남긴다.
        await customStatement("""
INSERT OR IGNORE INTO notification_settings (minute_of_day, style, enabled)
SELECT minute_of_day,
       coalesce((SELECT style FROM user_settings), 'comfort'),
       enabled
FROM old_settings ORDER BY enabled DESC, minute_of_day""");
        await customStatement('DROP TABLE old_settings');
        await m.dropColumn(userSettings, 'style');
        await m.dropColumn(cheers, 'slot');
      }
      if (from < 4) {
        await m.addColumn(userSettings, userSettings.notificationMode);
      }
      if (from < 5) {
        // 버전 3 전에는 위에서 새 구조로 만들었으므로 이미 있다.
        if (from >= 3) {
          await m.addColumn(notificationSettings, notificationSettings.phrase);
        }
        await m.addColumn(cheers, cheers.customText);
      }
      if (from < 6) {
        // 응원 ID만 UNIQUE이던 제약은 바꿀 수 없어 테이블을 다시 만든다. 예전
        // 지급액 10은 답장 점수와 같으므로 답장으로 옮긴다. 그래서 예전 응원은
        // 좋아요 점수만 더 받을 수 있다.
        await m.alterTable(
          TableMigration(
            xpGrants,
            newColumns: [xpGrants.kind],
            columnTransformer: {xpGrants.kind: Constant(XpKind.reply.name)},
          ),
        );
      }
    },
    beforeOpen: (details) async {
      // SQLite는 외래 키 검사가 기본으로 꺼져 있어 연결할 때마다 켜야 한다.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// 문구 ID별 예약 시각. [since]부터 받은 응원과 발송 전 예약을 모두 포함한다.
  Future<Map<String, List<DateTime>>> usedAtByPhrase(DateTime since) async {
    final rows = await (select(
      cheers,
    )..where((t) => t.scheduledAt.isBiggerOrEqualValue(since))).get();
    final usedAt = <String, List<DateTime>>{};
    for (final c in rows) {
      (usedAt[c.phraseId] ??= []).add(c.scheduledAt);
    }
    return usedAt;
  }
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
