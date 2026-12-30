import 'package:drift/drift.dart';

import 'enums.dart';

/// 온보딩을 마쳤는지. 항상 최대 한 행만 있으며, 행이 없으면 온보딩 전이다.
@DataClassName('UserSetting')
class UserSettings extends Table {
  // SQLite는 정수 기본 키의 DEFAULT를 무시하고 번호를 자동으로 매긴다.
  // 그래서 DB 기본값이 아니라 앱에서 항상 1을 넣는다.
  IntColumn get id => integer()
      .clientDefault(() => 1)
      .check(const CustomExpression<bool>('id = 1'))();

  @override
  Set<Column> get primaryKey => {id};

  /// 모든 알림에 같은 방식을 쓴다.
  TextColumn get notificationMode => textEnum<NotificationMode>().withDefault(
    Constant(NotificationMode.sound.name),
  )();
}

/// 매일 울리는 알림. DB를 처음 만들 때 기본값 3행이 들어간다.
@DataClassName('NotificationSetting')
class NotificationSettings extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 자정부터 지난 분. 예: 08:00은 480. 같은 시간의 알림은 만들 수 없다.
  IntColumn get minuteOfDay => integer().unique().check(
    const CustomExpression<bool>('minute_of_day BETWEEN 0 AND 1439'),
  )();
  TextColumn get style => textEnum<CheerStyle>()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  /// 사용자가 직접 쓴 문구. 있으면 [style] 대신 이 문구를 보낸다.
  TextColumn get phrase => text().nullable()();
}

/// 알림으로 예약했거나 받은 응원.
@DataClassName('Cheer')
@TableIndex(
  name: 'cheers_status_scheduled_at',
  columns: {#status, #scheduledAt},
)
class Cheers extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 문구 JSON의 `id`. 직접 쓴 문구는 `custom`.
  TextColumn get phraseId => text()();

  /// 직접 쓴 문구. 문구를 고치거나 지워도 받은 응원이 남도록 복사해 둔다.
  TextColumn get customText => text().nullable()();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get status => textEnum<CheerStatus>().withDefault(
    Constant(CheerStatus.scheduled.name),
  )();
}

/// 응원에 대한 반응. 응원 하나에 한 행만 있다.
@DataClassName('Reaction')
class Reactions extends Table {
  IntColumn get cheerId => integer().references(Cheers, #id)();
  BoolColumn get liked => boolean().withDefault(const Constant(false))();
  TextColumn get reply => text().nullable()();

  @override
  Set<Column> get primaryKey => {cheerId};
}

/// 경험치 지급 내역. 응원 ID와 종류의 UNIQUE 제약으로 중복 지급을 막는다.
@DataClassName('XpGrant')
class XpGrants extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cheerId => integer().references(Cheers, #id)();
  TextColumn get kind => textEnum<XpKind>()();
  IntColumn get amount => integer()();
  DateTimeColumn get grantedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {cheerId, kind},
  ];
}
