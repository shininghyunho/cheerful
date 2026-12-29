import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../data/phrases/cheer_phrase.dart';

/// 받은 응원 하나와 내 반응.
///
/// 앱에 포함된 문구에서 찾을 수 없으면 [phrase]가 null이고, 아직 반응하지
/// 않았으면 [reaction]이 null이다.
typedef HistoryEntry = ({Cheer cheer, CheerPhrase? phrase, Reaction? reaction});

/// 받은 응원을 최신순으로 정렬한 목록. 응원이나 반응이 바뀌면 다시 보낸다.
final historyProvider = StreamProvider.autoDispose<List<HistoryEntry>>((
  ref,
) async* {
  final db = ref.watch(databaseProvider);
  final phrases = await ref.watch(phrasesProvider.future);
  final phraseById = {for (final p in phrases) p.id: p};

  // 반응이 없는 응원도 나와야 하므로 LEFT JOIN을 쓴다.
  final query =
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

  yield* query.watch().map(
    (rows) => [
      for (final row in rows)
        (
          cheer: row.readTable(db.cheers),
          phrase: phraseById[row.readTable(db.cheers).phraseId],
          reaction: row.readTableOrNull(db.reactions),
        ),
    ],
  );
});
