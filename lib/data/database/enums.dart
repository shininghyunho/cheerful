// DB에는 아래 이름이 문자열 그대로 저장된다.
// 이름을 바꾸면 이미 저장된 데이터를 읽을 수 없으므로, 바꿀 때는
// schemaVersion을 올리고 저장된 값도 함께 바꾼다.

/// 응원 스타일. 문구 JSON의 `style` 값과 같다.
enum CheerStyle { comfort, advice, wakeup, quote, fortune, idiom }

/// 알림 시간대. 문구 JSON의 `times` 값과 같다.
enum TimeSlot { morning, afternoon, night }

/// 응원 알림이 울리는 방식. [sound]는 진동도 함께 울린다.
enum NotificationMode { sound, vibrate, silent }

/// 응원의 발송 상태.
///
/// [sent]는 예약 시각이 지났다는 뜻이며, 알림이 실제로 표시되었는지는 알 수 없다.
enum CheerStatus { scheduled, sent }

/// 경험치를 받는 반응. 응원 하나에서 종류마다 한 번씩 [amount]를 받는다.
enum XpKind {
  heart(5),
  reply(10);

  const XpKind(this.amount);

  final int amount;
}
