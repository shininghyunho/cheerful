import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';

/// 이번에 바뀐 경험치. 지급했으면 [amount]가 양수, 회수했으면 음수다.
typedef XpChange = ({XpKind kind, int amount});

/// 받은 응원에 대한 좋아요와 답장을 저장하고, 반응이 남아 있는 동안만 경험치를 준다.
///
/// 저장하는 메서드는 이번에 바뀐 경험치를, 그대로면 null을 준다.
class ReactionStore {
  ReactionStore({required this._db});

  final AppDatabase _db;

  Future<XpChange?> setLiked(int cheerId, bool liked) => _save(
    cheerId,
    ReactionsCompanion.insert(cheerId: Value(cheerId), liked: Value(liked)),
    kind: XpKind.heart,
    earned: liked,
  );

  /// 앞뒤 공백을 뺀 답장을 저장한다. 남은 글자가 없으면 답장을 지운다.
  Future<XpChange?> setReply(int cheerId, String text) {
    final reply = text.trim();
    return _save(
      cheerId,
      ReactionsCompanion.insert(
        cheerId: Value(cheerId),
        reply: Value(reply.isEmpty ? null : reply),
      ),
      kind: XpKind.reply,
      earned: reply.isNotEmpty,
    );
  }

  /// 이미 반응이 있으면 [change]에 넣은 값만 바뀌고 나머지는 유지된다.
  ///
  /// 반응과 경험치 중 하나만 저장되는 일이 없도록 트랜잭션으로 묶는다.
  Future<XpChange?> _save(
    int cheerId,
    ReactionsCompanion change, {
    required XpKind kind,
    required bool earned,
  }) => _db.transaction(() async {
    await _db.into(_db.reactions).insertOnConflictUpdate(change);
    if (!earned) {
      final revoked =
          await (_db.delete(_db.xpGrants)..where(
                (t) => t.cheerId.equals(cheerId) & t.kind.equalsValue(kind),
              ))
              .goAndReturn();
      // 예전 버전에서 받은 경험치는 점수가 다를 수 있어 저장된 값만큼 회수한다.
      return revoked.isEmpty
          ? null
          : (kind: kind, amount: -revoked.single.amount);
    }
    // 이미 지급한 종류면 UNIQUE 제약에 걸려 아무것도 저장되지 않고 null이 된다.
    final row = await _db
        .into(_db.xpGrants)
        .insertReturningOrNull(
          XpGrantsCompanion.insert(
            cheerId: cheerId,
            kind: kind,
            amount: kind.amount,
            grantedAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return row == null ? null : (kind: kind, amount: row.amount);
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
