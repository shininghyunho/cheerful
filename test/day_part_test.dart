import 'package:cheerful/app/day_part.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('시작 시각이 되면 시간대가 바뀐다', () {
    DayPart at(int hour, int minute) =>
        DayPart.at(DateTime(2026, 12, 30, hour, minute));

    expect(at(4, 59), DayPart.evening);
    expect(at(5, 0), DayPart.morning);
    expect(at(10, 59), DayPart.morning);
    expect(at(11, 0), DayPart.noon);
    expect(at(16, 59), DayPart.noon);
    expect(at(17, 0), DayPart.evening);
    expect(at(0, 0), DayPart.evening);
  });

  test('다음으로 시간대가 바뀌는 시각을 구한다', () {
    DateTime next(int hour) =>
        DayPart.nextChangeAfter(DateTime(2026, 12, 31, hour));

    expect(next(4), DateTime(2026, 12, 31, 5));
    expect(next(5), DateTime(2026, 12, 31, 11));
    expect(next(11), DateTime(2026, 12, 31, 17));
    // 저녁에는 다음 날 아침이다. 해가 바뀌는 날도 맞아야 한다.
    expect(next(17), DateTime(2027, 1, 1, 5));
  });
}
