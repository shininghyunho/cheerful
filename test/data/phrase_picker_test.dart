import 'dart:io';
import 'dart:math';

import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/data/phrases/phrase_picker.dart';
import 'package:flutter_test/flutter_test.dart';

CheerPhrase phrase(
  String id, {
  CheerStyle style = CheerStyle.work,
  Set<TimeSlot> times = const {TimeSlot.morning},
}) => CheerPhrase(id: id, style: style, times: times, text: id);

final at = DateTime(2026, 12, 30, 8);

/// 랜덤 값을 바꿔 가며 100번 골라, 나온 문구 ID를 모두 모은다.
Set<String> pickedIds(
  List<CheerPhrase> phrases, [
  Map<String, DateTime> lastUsedAt = const {},
]) => {
  for (var seed = 0; seed < 100; seed++)
    pickPhrase(
      phrases: phrases,
      style: CheerStyle.work,
      slot: TimeSlot.morning,
      scheduledAt: at,
      lastUsedAt: lastUsedAt,
      random: Random(seed),
    ).id,
};

void main() {
  final samples = parsePhrases(
    File('assets/content/cheers_sample.json').readAsStringSync(),
  );

  test('스타일과 시간대가 맞는 문구만 고른다', () {
    expect(
      pickedIds([
        phrase('a'),
        phrase('b', times: {TimeSlot.morning, TimeSlot.night}),
        phrase('다른 스타일', style: CheerStyle.family),
        phrase('다른 시간대', times: {TimeSlot.night}),
      ]),
      {'a', 'b'},
    );
  });

  test('30일 안에 나온 문구와 이미 예약된 문구를 제외한다', () {
    expect(
      pickedIds(
        [phrase('29일 전'), phrase('30일 전'), phrase('예약됨'), phrase('처음')],
        {
          '29일 전': at.subtract(const Duration(days: 29)),
          '30일 전': at.subtract(const Duration(days: 30)),
          '예약됨': at.add(const Duration(days: 3)),
        },
      ),
      {'30일 전', '처음'},
    );
  });

  test('쓸 수 있는 문구가 없으면 가장 오래전에 쓴 문구를 고른다', () {
    expect(
      pickedIds(
        [phrase('a'), phrase('b'), phrase('c')],
        {
          'a': at.subtract(const Duration(days: 2)),
          'b': at.subtract(const Duration(days: 9)),
          'c': at.subtract(const Duration(days: 5)),
        },
      ),
      {'b'},
    );
  });

  test('조건에 맞는 문구가 하나도 없으면 오류가 난다', () {
    expect(() => pickedIds([]), throwsStateError);
  });

  test('샘플 문구는 ID가 겹치지 않는다', () {
    expect({for (final p in samples) p.id}, hasLength(samples.length));
  });

  test('샘플로 14일치를 골라도 문구를 모두 쓰기 전에는 반복하지 않는다', () {
    for (final style in CheerStyle.values) {
      for (final slot in TimeSlot.values) {
        final total = samples
            .where((p) => p.style == style && p.times.contains(slot))
            .length;
        final lastUsedAt = <String, DateTime>{};
        final picked = <String>[];
        for (var day = 0; day < 14; day++) {
          final scheduledAt = at.add(Duration(days: day));
          final p = pickPhrase(
            phrases: samples,
            style: style,
            slot: slot,
            scheduledAt: scheduledAt,
            lastUsedAt: lastUsedAt,
            random: Random(day),
          );
          lastUsedAt[p.id] = scheduledAt;
          picked.add(p.id);
        }
        expect(
          picked.take(total).toSet(),
          hasLength(min(total, 14)),
          reason: '${style.name}, ${slot.name}',
        );
      }
    }
  });
}
