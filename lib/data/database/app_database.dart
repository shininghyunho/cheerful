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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await batch((b) {
        b.insertAll(notificationSettings, [
          for (final (slot, minute) in const [
            (TimeSlot.morning, 8 * 60),
            (TimeSlot.afternoon, 15 * 60),
            (TimeSlot.night, 22 * 60 + 30),
          ])
            NotificationSettingsCompanion.insert(
              slot: slot,
              minuteOfDay: minute,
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
    },
    beforeOpen: (details) async {
      // SQLite는 외래 키 검사가 기본으로 꺼져 있어 연결할 때마다 켜야 한다.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// 문구 ID별로 가장 늦은 예약 시각. 받은 응원과 발송 전 예약을 모두 포함한다.
  Future<Map<String, DateTime>> lastUsedAtByPhrase() async {
    final lastUsedAt = cheers.scheduledAt.max();
    final query = selectOnly(cheers)
      ..addColumns([cheers.phraseId, lastUsedAt])
      ..groupBy([cheers.phraseId]);
    return {
      for (final row in await query.get())
        row.read(cheers.phraseId)!: row.read(lastUsedAt)!,
    };
  }
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
