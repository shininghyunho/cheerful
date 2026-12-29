import 'dart:math';

import '../database/enums.dart';
import 'cheer_phrase.dart';

/// 같은 문구를 다시 쓰지 않는 기간.
const reuseInterval = Duration(days: 30);

/// [scheduledAt]에 보낼 문구를 랜덤으로 고른다.
///
/// [lastUsedAt]은 문구 ID별로 가장 늦은 예약 시각이다. 이미 받은 응원과 아직
/// 발송되지 않은 예약을 모두 포함해야 한다. 여러 건을 연달아 예약할 때는
/// 하나 고를 때마다 이 값도 갱신해야 한다.
///
/// 30일 규칙을 지키는 문구가 없으면 가장 오래전에 쓴 문구를 다시 쓴다.
CheerPhrase pickPhrase({
  required List<CheerPhrase> phrases,
  required CheerStyle style,
  required TimeSlot slot,
  required DateTime scheduledAt,
  required Map<String, DateTime> lastUsedAt,
  required Random random,
}) {
  final matching = [
    for (final p in phrases)
      if (p.style == style && p.times.contains(slot)) p,
  ];
  if (matching.isEmpty) {
    throw StateError('문구가 없습니다: ${style.name}, ${slot.name}');
  }

  final reusableUntil = scheduledAt.subtract(reuseInterval);
  final available = [
    for (final p in matching)
      if (!(lastUsedAt[p.id]?.isAfter(reusableUntil) ?? false)) p,
  ];
  if (available.isNotEmpty) return available[random.nextInt(available.length)];

  // 여기서는 모든 문구가 lastUsedAt에 있다. 없는 문구는 위에서 선택된다.
  return matching.reduce(
    (a, b) => lastUsedAt[b.id]!.isBefore(lastUsedAt[a.id]!) ? b : a,
  );
}
