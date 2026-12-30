import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/features/character/character_store.dart';
import 'package:cheerful/features/cheer/reaction_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('경험치 100마다 레벨이 끝없이 오른다', () {
    expect([0, 99, 100, 199, 200, 2900, 1000000].map(levelFor), [
      1,
      1,
      2,
      2,
      3,
      30,
      10001,
    ]);
  });

  test('레벨 10과 30에서 캐릭터 단계가 바뀐다', () {
    expect([1, 9, 10, 29, 30, 10001].map(stageFor), [1, 1, 2, 2, 3, 3]);
  });

  group('경험치 지급', () {
    late AppDatabase db;
    late ReactionStore store;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      store = ReactionStore(db: db);
    });
    tearDown(() => db.close());

    Future<int> insertCheer() => db
        .into(db.cheers)
        .insert(
          CheersCompanion.insert(
            phraseId: 'advice-001',
            scheduledAt: DateTime(2026, 12, 1, 8),
          ),
        );

    Future<List<(int, int)>> grants() async => [
      for (final g in await db.select(db.xpGrants).get()) (g.cheerId, g.amount),
    ];

    test('좋아요는 5, 답장은 10을 지급하고 둘 다 하면 15다', () async {
      final id = await insertCheer();
      expect(await store.setLiked(id, true), XpKind.heart);
      expect(await store.setReply(id, '고마워'), XpKind.reply);
      expect(await grants(), [(id, 5), (id, 10)]);

      final reaction = await db.select(db.reactions).getSingle();
      expect((reaction.liked, reaction.reply), (true, '고마워'));
    });

    test('좋아요를 취소했다가 다시 눌러도 추가로 지급하거나 회수하지 않는다', () async {
      final id = await insertCheer();
      await store.setLiked(id, true);
      expect(await store.setLiked(id, false), isNull);
      expect(await store.setLiked(id, true), isNull);
      expect(await grants(), [(id, 5)]);
    });

    test('답장을 고치거나 지웠다가 다시 써도 한 번만 지급한다', () async {
      final id = await insertCheer();
      await store.setReply(id, '고마워');
      expect(await store.setReply(id, '또 고마워'), isNull);
      expect(await store.setReply(id, ''), isNull);
      expect(await store.setReply(id, '다시'), isNull);
      expect(await grants(), [(id, 10)]);
    });

    test('좋아요 취소와 빈 답장에는 지급하지 않는다', () async {
      final id = await insertCheer();
      expect(await store.setLiked(id, false), isNull);
      expect(await store.setReply(id, '   '), isNull);
      expect(await grants(), isEmpty);
    });

    test('다른 응원에는 각각 지급한다', () async {
      final first = await insertCheer();
      final second = await insertCheer();
      await store.setLiked(first, true);
      await store.setLiked(second, true);
      expect(await grants(), [(first, 5), (second, 5)]);
    });
  });
}
