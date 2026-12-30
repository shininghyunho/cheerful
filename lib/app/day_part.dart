import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 화면의 배경과 색을 정하는 시간대.
enum DayPart {
  morning(startHour: 5),
  noon(startHour: 11),
  evening(startHour: 17);

  const DayPart({required this.startHour});

  final int startHour;

  /// [time]이 속한 시간대. 자정부터 아침 전까지는 저녁이다.
  static DayPart at(DateTime time) =>
      values.lastWhere((p) => time.hour >= p.startHour, orElse: () => evening);

  /// [time] 다음으로 시간대가 바뀌는 시각.
  static DateTime nextChangeAfter(DateTime time) {
    final next = values.where((p) => p.startHour > time.hour).firstOrNull;
    return next == null
        ? DateTime(time.year, time.month, time.day + 1, morning.startHour)
        : DateTime(time.year, time.month, time.day, next.startHour);
  }
}

/// 지금 시간대. 앱을 켜 둔 사이에 시간대가 바뀌면 스스로 갱신한다.
final dayPartProvider = Provider<DayPart>((ref) {
  final now = DateTime.now();
  final timer = Timer(
    DayPart.nextChangeAfter(now).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return DayPart.at(now);
});
