import 'dart:math';

import '../database/enums.dart';
import 'cheer_phrase.dart';

/// 같은 문구를 다시 쓰지 않는 기간.
const reuseInterval = Duration(days: 30);

/// [scheduledAt]에 보낼 문구를 랜덤으로 고른다.
///
/// [usedAt]은 문구 ID별 예약 시각이다. 이미 받은 응원과 아직 발송되지 않은
/// 예약을 모두 포함해야 한다. 여러 건을 연달아 예약할 때는 하나 고를 때마다
/// 이 값도 갱신해야 한다.
///
/// 앞뒤 30일 안에 쓰지 않은 문구가 없으면, 쓴 시각이 가장 멀리 떨어진 문구를
/// 다시 쓴다.
CheerPhrase pickPhrase({
  required List<CheerPhrase> phrases,
  required CheerStyle style,
  required TimeSlot slot,
  required DateTime scheduledAt,
  required Map<String, List<DateTime>> usedAt,
  required Random random,
}) {
  final matching = [
    for (final p in phrases)
      if (p.style == style && p.times.contains(slot)) p,
  ];
  if (matching.isEmpty) {
    throw StateError('문구가 없습니다: ${style.name}, ${slot.name}');
  }

  // 30일 이상 떨어진 문구는 모두 똑같이 취급한다.
  final distance = {
    for (final p in matching)
      p: (usedAt[p.id] ?? const <DateTime>[])
          .map((t) => t.difference(scheduledAt).abs())
          .fold(reuseInterval, (a, b) => b < a ? b : a),
  };
  final farthest = distance.values.reduce((a, b) => a > b ? a : b);
  final best = [
    for (final p in matching)
      if (distance[p] == farthest) p,
  ];
  return best[random.nextInt(best.length)];
}
