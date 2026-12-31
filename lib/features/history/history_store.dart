import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show DateUtils;

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../data/phrases/cheer_phrase.dart';

/// 받은 응원 하나와 내 반응.
///
/// 앱에 포함된 문구에서 찾을 수 없으면 [phrase]가 null이고, 아직 반응하지
/// 않았으면 [reaction]이 null이다.
typedef HistoryEntry = ({Cheer cheer, CheerPhrase? phrase, Reaction? reaction});

/// 기록에서 한 번에 읽는 개수. 한 화면에 보이는 개수보다 충분히 많아야 다음
/// 페이지가 보이기 전에 미리 읽을 수 있다.
const historyPageSize = 30;

/// 기록 화면의 한 항목. [startsDate]가 true면 이 항목부터 날짜가 바뀐다.
typedef HistoryItem = ({HistoryEntry entry, bool startsDate});

/// 받은 응원의 개수. [likedOnly]면 좋아요를 누른 응원만 센다.
final historyCountProvider = StreamProvider.autoDispose.family<int, bool>((
  ref,
  likedOnly,
) {
  final db = ref.watch(databaseProvider);
  final liked = db.selectOnly(db.reactions)
    ..addColumns([db.reactions.cheerId])
    ..where(db.reactions.liked.equals(true));
  return db.cheers
      .count(
        where: (t) {
          final sent = t.status.equalsValue(CheerStatus.sent);
          return likedOnly ? sent & t.id.isInQuery(liked) : sent;
        },
      )
      .watchSingle();
});

/// 페이지 번호(첫 페이지는 0)와 좋아요를 누른 응원만 읽을지 여부.
typedef HistoryPage = ({int page, bool likedOnly});

/// 받은 응원을 최신순으로 [historyPageSize]개씩 나눈 페이지.
///
/// 응원이나 반응이 바뀌면 다시 보내고, 구독하는 항목이 없으면 메모리에서 지운다.
final historyPageProvider = StreamProvider.autoDispose
    .family<List<HistoryItem>, HistoryPage>((ref, key) async* {
      final (:page, :likedOnly) = key;
      final db = ref.watch(databaseProvider);
      final phraseById = await ref.watch(_phraseByIdProvider.future);

      // 첫 항목의 날짜를 바로 위 항목과 비교하려고 이전 페이지의 마지막 항목도
      // 함께 읽는다.
      final extra = page == 0 ? 0 : 1;
      final query = _sentCheers(
        db,
      )..limit(historyPageSize + extra, offset: page * historyPageSize - extra);
      if (likedOnly) query.where(db.reactions.liked.equals(true));

      yield* query.watch().map((rows) {
        final entries = [for (final row in rows) _toEntry(db, row, phraseById)];
        return [
          for (var i = extra; i < entries.length; i++)
            (
              entry: entries[i],
              startsDate:
                  i == 0 ||
                  !DateUtils.isSameDay(
                    entries[i - 1].cheer.scheduledAt,
                    entries[i].cheer.scheduledAt,
                  ),
            ),
        ];
      });
    });

/// [cheer]의 문구. 직접 쓴 문구가 아니고 앱에도 없으면 null.
CheerPhrase? phraseOf(Cheer cheer, Map<String, CheerPhrase> phraseById) =>
    switch (cheer.customText) {
      final text? => CheerPhrase(
        id: cheer.phraseId,
        style: CheerStyle.comfort,
        times: const {},
        text: text,
      ),
      null => phraseById[cheer.phraseId],
    };

/// 문구를 보여줄 수 있는 응원 중 가장 최근에 받은 것. 없으면 null.
final latestCheerProvider = StreamProvider.autoDispose<HistoryEntry?>((
  ref,
) async* {
  final db = ref.watch(databaseProvider);
  final phraseById = await ref.watch(_phraseByIdProvider.future);
  final query = _sentCheers(db)
    ..where(
      db.cheers.phraseId.isIn(phraseById.keys) |
          db.cheers.customText.isNotNull(),
    )
    ..limit(1);
  yield* query.watchSingleOrNull().map(
    (row) => row == null ? null : _toEntry(db, row, phraseById),
  );
});

final _phraseByIdProvider = FutureProvider<Map<String, CheerPhrase>>(
  (ref) async => {
    for (final phrase in await ref.watch(phrasesProvider.future))
      phrase.id: phrase,
  },
);

/// 받은 응원을 최신순으로 조회한다. 반응이 없는 응원도 나와야 하므로 LEFT
/// JOIN을 쓴다.
JoinedSelectStatement _sentCheers(AppDatabase db) =>
    db.select(db.cheers).join([
        leftOuterJoin(
          db.reactions,
          db.reactions.cheerId.equalsExp(db.cheers.id),
        ),
      ])
      ..where(db.cheers.status.equalsValue(CheerStatus.sent))
      ..orderBy([
        OrderingTerm.desc(db.cheers.scheduledAt),
        OrderingTerm.desc(db.cheers.id),
      ]);

HistoryEntry _toEntry(
  AppDatabase db,
  TypedResult row,
  Map<String, CheerPhrase> phraseById,
) {
  final cheer = row.readTable(db.cheers);
  return (
    cheer: cheer,
    phrase: phraseOf(cheer, phraseById),
    reaction: row.readTableOrNull(db.reactions),
  );
}
