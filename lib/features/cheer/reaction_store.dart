import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';

/// 받은 응원에 대한 좋아요와 답장을 저장하고, 종류마다 한 번씩 경험치를 지급한다.
///
/// 저장하는 메서드는 이번에 경험치를 지급한 종류를, 지급하지 않았으면 null을 준다.
class ReactionStore {
  ReactionStore({required this._db});

  final AppDatabase _db;

  Future<XpKind?> setLiked(int cheerId, bool liked) => _save(
    cheerId,
    ReactionsCompanion.insert(cheerId: Value(cheerId), liked: Value(liked)),
    grant: liked ? XpKind.heart : null,
  );

  /// 앞뒤 공백을 뺀 답장을 저장한다. 남은 글자가 없으면 답장을 지운다.
  Future<XpKind?> setReply(int cheerId, String text) {
    final reply = text.trim();
    return _save(
      cheerId,
      ReactionsCompanion.insert(
        cheerId: Value(cheerId),
        reply: Value(reply.isEmpty ? null : reply),
      ),
      grant: reply.isEmpty ? null : XpKind.reply,
    );
  }

  /// 이미 반응이 있으면 [change]에 넣은 값만 바뀌고 나머지는 유지된다.
  ///
  /// 반응과 경험치 중 하나만 저장되는 일이 없도록 트랜잭션으로 묶는다.
  Future<XpKind?> _save(
    int cheerId,
    ReactionsCompanion change, {
    required XpKind? grant,
  }) => _db.transaction(() async {
    await _db.into(_db.reactions).insertOnConflictUpdate(change);
    if (grant == null) return null;
    // 이미 지급한 종류면 UNIQUE 제약에 걸려 아무것도 저장되지 않고 null이 된다.
    final row = await _db
        .into(_db.xpGrants)
        .insertReturningOrNull(
          XpGrantsCompanion.insert(
            cheerId: cheerId,
            kind: grant,
            amount: grant.amount,
            grantedAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return row == null ? null : grant;
  });
}

final reactionStoreProvider = Provider<ReactionStore>(
  (ref) => ReactionStore(db: ref.watch(databaseProvider)),
);

/// 응원 하나에 대한 반응. 아직 반응하지 않았으면 null.
final reactionProvider = StreamProvider.autoDispose.family<Reaction?, int>((
  ref,
  cheerId,
) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.reactions,
  )..where((t) => t.cheerId.equals(cheerId))).watchSingleOrNull();
});
