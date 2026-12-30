import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';

/// 응원 하나에 처음 반응했을 때 받는 경험치.
const xpPerCheer = 10;

/// 레벨을 하나 올리는 데 필요한 경험치. 모든 레벨이 같다.
const xpPerLevel = 100;

/// 누적 경험치에 해당하는 레벨. 1부터 시작하고 상한이 없다.
int levelFor(int xp) => xp ~/ xpPerLevel + 1;

/// 레벨에 해당하는 캐릭터 단계(1~3). 단계마다 외형이 다르다.
int stageFor(int level) => switch (level) {
  < 10 => 1,
  < 30 => 2,
  _ => 3,
};

/// 지금까지 받은 경험치의 합. 새로 지급되면 다시 보낸다.
final totalXpProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(databaseProvider);
  final total = db.xpGrants.amount.sum();
  final query = db.selectOnly(db.xpGrants)..addColumns([total]);
  // 지급 내역이 없으면 SUM 결과가 null이다.
  return query.watchSingle().map((row) => row.read(total) ?? 0);
});
