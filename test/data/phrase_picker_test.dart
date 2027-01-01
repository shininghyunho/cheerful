import 'dart:io';
import 'dart:math';

import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/data/phrases/phrase_picker.dart';
import 'package:flutter_test/flutter_test.dart';

CheerPhrase phrase(
  String id, {
  CheerStyle style = CheerStyle.advice,
  Set<TimeSlot> times = const {TimeSlot.morning},
}) => CheerPhrase(id: id, style: style, times: times, text: id);

final at = DateTime(2026, 12, 30, 8);

/// 랜덤 값을 바꿔 가며 100번 골라, 나온 문구 ID를 모두 모은다.
Set<String> pickedIds(
  List<CheerPhrase> phrases, [
  Map<String, List<DateTime>> usedAt = const {},
]) => {
  for (var seed = 0; seed < 100; seed++)
    pickPhrase(
      phrases: phrases,
      style: CheerStyle.advice,
      slot: TimeSlot.morning,
      scheduledAt: at,
      usedAt: usedAt,
      random: Random(seed),
    ).id,
};

void main() {
  final all = parsePhrases(
    File('assets/content/cheers.json').readAsStringSync(),
  );

  test('스타일과 시간대가 맞는 문구만 고른다', () {
    expect(
      pickedIds([
        phrase('a'),
        phrase('b', times: {TimeSlot.morning, TimeSlot.night}),
        phrase('다른 스타일', style: CheerStyle.quote),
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
          '29일 전': [at.subtract(const Duration(days: 29))],
          '30일 전': [at.subtract(const Duration(days: 30))],
          '예약됨': [at.add(const Duration(days: 3))],
        },
      ),
      {'30일 전', '처음'},
    );
  });

  test('쓸 수 있는 문구가 없으면 쓴 시각이 가장 멀리 떨어진 문구를 고른다', () {
    expect(
      pickedIds(
        [phrase('a'), phrase('b'), phrase('c')],
        {
          // 마지막 예약은 멀지만 이틀 전에도 썼다.
          'a': [
            at.subtract(const Duration(days: 2)),
            at.add(const Duration(days: 29)),
          ],
          'b': [at.subtract(const Duration(days: 9))],
          'c': [at.add(const Duration(days: 5))],
        },
      ),
      {'b'},
    );
  });

  test('조건에 맞는 문구가 하나도 없으면 오류가 난다', () {
    expect(() => pickedIds([]), throwsStateError);
  });

  test('문구는 스타일마다 600개이고 ID와 내용이 겹치지 않는다', () {
    for (final style in CheerStyle.values) {
      expect(all.where((p) => p.style == style), hasLength(600));
    }
    expect({for (final p in all) p.id}, hasLength(all.length));
    // 띄어쓰기와 문장 부호만 다른 문구도 같은 문구로 본다.
    final letters = RegExp('[^가-힣a-zA-Z0-9]');
    expect({
      for (final p in all) p.text.replaceAll(letters, ''),
    }, hasLength(all.length));
  });

  test('작자는 명언에만 있고, 모든 명언에 있다', () {
    for (final p in all) {
      expect(p.author != null, p.style == CheerStyle.quote, reason: p.id);
    }
  });

  test('사자성어는 "사자성어(한자) — 뜻" 형식이고 모든 시간대에 나온다', () {
    final format = RegExp(r'^[가-힣]{4,5}\([一-鿿豈-﫿]{4,5}\) — .+\.$');
    for (final p in all.where((p) => p.style == CheerStyle.idiom)) {
      expect(p.text, matches(format), reason: p.id);
      expect(p.times, TimeSlot.values.toSet(), reason: p.id);
    }
  });

  test('작자를 모르는 명언은 표기가 하나다', () {
    expect(all.map((p) => p.author), isNot(contains('작자미상')));
  });

  test('하루 3개씩 90일을 골라도 30일 안에 같은 문구가 나오지 않는다', () {
    for (final style in CheerStyle.values) {
      final usedAt = <String, List<DateTime>>{};
      final random = Random(1);
      for (var day = 0; day < 90; day++) {
        for (final slot in TimeSlot.values) {
          final scheduledAt = at.add(
            Duration(days: day, hours: slot.index * 7),
          );
          final p = pickPhrase(
            phrases: all,
            style: style,
            slot: slot,
            scheduledAt: scheduledAt,
            usedAt: usedAt,
            random: random,
          );
          final last = usedAt[p.id]?.last;
          if (last != null) {
            expect(
              scheduledAt.difference(last),
              greaterThanOrEqualTo(reuseInterval),
              reason: p.id,
            );
          }
          (usedAt[p.id] ??= []).add(scheduledAt);
        }
      }
    }
  });
}
