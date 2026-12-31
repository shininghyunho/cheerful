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

    const heart = (kind: XpKind.heart, amount: 5);
    const reply = (kind: XpKind.reply, amount: 10);
    const heartBack = (kind: XpKind.heart, amount: -5);
    const replyBack = (kind: XpKind.reply, amount: -10);

    test('좋아요는 5, 답장은 10을 지급하고 둘 다 하면 15다', () async {
      final id = await insertCheer();
      expect(await store.setLiked(id, true), heart);
      expect(await store.setReply(id, '고마워'), reply);
      expect(await grants(), [(id, 5), (id, 10)]);

      final reaction = await db.select(db.reactions).getSingle();
      expect((reaction.liked, reaction.reply), (true, '고마워'));
    });

    test('좋아요를 취소하면 회수하고, 다시 누르면 다시 지급한다', () async {
      final id = await insertCheer();
      await store.setReply(id, '고마워');
      for (var i = 0; i < 2; i++) {
        expect(await store.setLiked(id, true), heart);
        expect(await store.setLiked(id, true), isNull);
        expect(await store.setLiked(id, false), heartBack);
        expect(await store.setLiked(id, false), isNull);
      }
      expect(await grants(), [(id, 10)]);
    });

    test('답장을 지우면 회수하고, 다시 쓰면 다시 지급한다. 고치면 그대로다', () async {
      final id = await insertCheer();
      await store.setLiked(id, true);
      expect(await store.setReply(id, '고마워'), reply);
      expect(await store.setReply(id, '또 고마워'), isNull);
      expect(await store.setReply(id, ''), replyBack);
      expect(await store.setReply(id, ''), isNull);
      expect(await store.setReply(id, '다시'), reply);
      expect(await grants(), [(id, 5), (id, 10)]);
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

      // 한 응원을 취소해도 다른 응원의 경험치는 남는다.
      await store.setLiked(first, false);
      expect(await grants(), [(second, 5)]);
    });
  });
}
