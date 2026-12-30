// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UserSettingsTable extends UserSettings
    with TableInfo<$UserSettingsTable, UserSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('id = 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => 1,
  );
  @override
  late final GeneratedColumnWithTypeConverter<NotificationMode, String>
  notificationMode =
      GeneratedColumn<String>(
        'notification_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(NotificationMode.sound.name),
      ).withConverter<NotificationMode>(
        $UserSettingsTable.$converternotificationMode,
      );
  @override
  List<GeneratedColumn> get $columns => [id, notificationMode];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      notificationMode: $UserSettingsTable.$converternotificationMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}notification_mode'],
        )!,
      ),
    );
  }

  @override
  $UserSettingsTable createAlias(String alias) {
    return $UserSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<NotificationMode, String, String>
  $converternotificationMode = const EnumNameConverter<NotificationMode>(
    NotificationMode.values,
  );
}

class UserSetting extends DataClass implements Insertable<UserSetting> {
  final int id;

  /// 모든 알림에 같은 방식을 쓴다.
  final NotificationMode notificationMode;
  const UserSetting({required this.id, required this.notificationMode});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['notification_mode'] = Variable<String>(
        $UserSettingsTable.$converternotificationMode.toSql(notificationMode),
      );
    }
    return map;
  }

  UserSettingsCompanion toCompanion(bool nullToAbsent) {
    return UserSettingsCompanion(
      id: Value(id),
      notificationMode: Value(notificationMode),
    );
  }

  factory UserSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSetting(
      id: serializer.fromJson<int>(json['id']),
      notificationMode: $UserSettingsTable.$converternotificationMode.fromJson(
        serializer.fromJson<String>(json['notificationMode']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'notificationMode': serializer.toJson<String>(
        $UserSettingsTable.$converternotificationMode.toJson(notificationMode),
      ),
    };
  }

  UserSetting copyWith({int? id, NotificationMode? notificationMode}) =>
      UserSetting(
        id: id ?? this.id,
        notificationMode: notificationMode ?? this.notificationMode,
      );
  UserSetting copyWithCompanion(UserSettingsCompanion data) {
    return UserSetting(
      id: data.id.present ? data.id.value : this.id,
      notificationMode: data.notificationMode.present
          ? data.notificationMode.value
          : this.notificationMode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSetting(')
          ..write('id: $id, ')
          ..write('notificationMode: $notificationMode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, notificationMode);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSetting &&
          other.id == this.id &&
          other.notificationMode == this.notificationMode);
}

class UserSettingsCompanion extends UpdateCompanion<UserSetting> {
  final Value<int> id;
  final Value<NotificationMode> notificationMode;
  const UserSettingsCompanion({
    this.id = const Value.absent(),
    this.notificationMode = const Value.absent(),
  });
  UserSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.notificationMode = const Value.absent(),
  });
  static Insertable<UserSetting> custom({
    Expression<int>? id,
    Expression<String>? notificationMode,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (notificationMode != null) 'notification_mode': notificationMode,
    });
  }

  UserSettingsCompanion copyWith({
    Value<int>? id,
    Value<NotificationMode>? notificationMode,
  }) {
    return UserSettingsCompanion(
      id: id ?? this.id,
      notificationMode: notificationMode ?? this.notificationMode,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (notificationMode.present) {
      map['notification_mode'] = Variable<String>(
        $UserSettingsTable.$converternotificationMode.toSql(
          notificationMode.value,
        ),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSettingsCompanion(')
          ..write('id: $id, ')
          ..write('notificationMode: $notificationMode')
          ..write(')'))
        .toString();
  }
}

class $NotificationSettingsTable extends NotificationSettings
    with TableInfo<$NotificationSettingsTable, NotificationSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _minuteOfDayMeta = const VerificationMeta(
    'minuteOfDay',
  );
  @override
  late final GeneratedColumn<int> minuteOfDay = GeneratedColumn<int>(
    'minute_of_day',
    aliasedName,
    false,
    check: () =>
        const CustomExpression<bool>('minute_of_day BETWEEN 0 AND 1439'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CheerStyle, String> style =
      GeneratedColumn<String>(
        'style',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CheerStyle>($NotificationSettingsTable.$converterstyle);
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _phraseMeta = const VerificationMeta('phrase');
  @override
  late final GeneratedColumn<String> phrase = GeneratedColumn<String>(
    'phrase',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    minuteOfDay,
    style,
    enabled,
    phrase,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('minute_of_day')) {
      context.handle(
        _minuteOfDayMeta,
        minuteOfDay.isAcceptableOrUnknown(
          data['minute_of_day']!,
          _minuteOfDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minuteOfDayMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('phrase')) {
      context.handle(
        _phraseMeta,
        phrase.isAcceptableOrUnknown(data['phrase']!, _phraseMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      minuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute_of_day'],
      )!,
      style: $NotificationSettingsTable.$converterstyle.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}style'],
        )!,
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      phrase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phrase'],
      ),
    );
  }

  @override
  $NotificationSettingsTable createAlias(String alias) {
    return $NotificationSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CheerStyle, String, String> $converterstyle =
      const EnumNameConverter<CheerStyle>(CheerStyle.values);
}

class NotificationSetting extends DataClass
    implements Insertable<NotificationSetting> {
  final int id;

  /// 자정부터 지난 분. 예: 08:00은 480. 같은 시간의 알림은 만들 수 없다.
  final int minuteOfDay;
  final CheerStyle style;
  final bool enabled;

  /// 사용자가 직접 쓴 문구. 있으면 [style] 대신 이 문구를 보낸다.
  final String? phrase;
  const NotificationSetting({
    required this.id,
    required this.minuteOfDay,
    required this.style,
    required this.enabled,
    this.phrase,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['minute_of_day'] = Variable<int>(minuteOfDay);
    {
      map['style'] = Variable<String>(
        $NotificationSettingsTable.$converterstyle.toSql(style),
      );
    }
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || phrase != null) {
      map['phrase'] = Variable<String>(phrase);
    }
    return map;
  }

  NotificationSettingsCompanion toCompanion(bool nullToAbsent) {
    return NotificationSettingsCompanion(
      id: Value(id),
      minuteOfDay: Value(minuteOfDay),
      style: Value(style),
      enabled: Value(enabled),
      phrase: phrase == null && nullToAbsent
          ? const Value.absent()
          : Value(phrase),
    );
  }

  factory NotificationSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationSetting(
      id: serializer.fromJson<int>(json['id']),
      minuteOfDay: serializer.fromJson<int>(json['minuteOfDay']),
      style: $NotificationSettingsTable.$converterstyle.fromJson(
        serializer.fromJson<String>(json['style']),
      ),
      enabled: serializer.fromJson<bool>(json['enabled']),
      phrase: serializer.fromJson<String?>(json['phrase']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'minuteOfDay': serializer.toJson<int>(minuteOfDay),
      'style': serializer.toJson<String>(
        $NotificationSettingsTable.$converterstyle.toJson(style),
      ),
      'enabled': serializer.toJson<bool>(enabled),
      'phrase': serializer.toJson<String?>(phrase),
    };
  }

  NotificationSetting copyWith({
    int? id,
    int? minuteOfDay,
    CheerStyle? style,
    bool? enabled,
    Value<String?> phrase = const Value.absent(),
  }) => NotificationSetting(
    id: id ?? this.id,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    style: style ?? this.style,
    enabled: enabled ?? this.enabled,
    phrase: phrase.present ? phrase.value : this.phrase,
  );
  NotificationSetting copyWithCompanion(NotificationSettingsCompanion data) {
    return NotificationSetting(
      id: data.id.present ? data.id.value : this.id,
      minuteOfDay: data.minuteOfDay.present
          ? data.minuteOfDay.value
          : this.minuteOfDay,
      style: data.style.present ? data.style.value : this.style,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      phrase: data.phrase.present ? data.phrase.value : this.phrase,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationSetting(')
          ..write('id: $id, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('style: $style, ')
          ..write('enabled: $enabled, ')
          ..write('phrase: $phrase')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, minuteOfDay, style, enabled, phrase);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationSetting &&
          other.id == this.id &&
          other.minuteOfDay == this.minuteOfDay &&
          other.style == this.style &&
          other.enabled == this.enabled &&
          other.phrase == this.phrase);
}

class NotificationSettingsCompanion
    extends UpdateCompanion<NotificationSetting> {
  final Value<int> id;
  final Value<int> minuteOfDay;
  final Value<CheerStyle> style;
  final Value<bool> enabled;
  final Value<String?> phrase;
  const NotificationSettingsCompanion({
    this.id = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.style = const Value.absent(),
    this.enabled = const Value.absent(),
    this.phrase = const Value.absent(),
  });
  NotificationSettingsCompanion.insert({
    this.id = const Value.absent(),
    required int minuteOfDay,
    required CheerStyle style,
    this.enabled = const Value.absent(),
    this.phrase = const Value.absent(),
  }) : minuteOfDay = Value(minuteOfDay),
       style = Value(style);
  static Insertable<NotificationSetting> custom({
    Expression<int>? id,
    Expression<int>? minuteOfDay,
    Expression<String>? style,
    Expression<bool>? enabled,
    Expression<String>? phrase,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (minuteOfDay != null) 'minute_of_day': minuteOfDay,
      if (style != null) 'style': style,
      if (enabled != null) 'enabled': enabled,
      if (phrase != null) 'phrase': phrase,
    });
  }

  NotificationSettingsCompanion copyWith({
    Value<int>? id,
    Value<int>? minuteOfDay,
    Value<CheerStyle>? style,
    Value<bool>? enabled,
    Value<String?>? phrase,
  }) {
    return NotificationSettingsCompanion(
      id: id ?? this.id,
      minuteOfDay: minuteOfDay ?? this.minuteOfDay,
      style: style ?? this.style,
      enabled: enabled ?? this.enabled,
      phrase: phrase ?? this.phrase,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (minuteOfDay.present) {
      map['minute_of_day'] = Variable<int>(minuteOfDay.value);
    }
    if (style.present) {
      map['style'] = Variable<String>(
        $NotificationSettingsTable.$converterstyle.toSql(style.value),
      );
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (phrase.present) {
      map['phrase'] = Variable<String>(phrase.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationSettingsCompanion(')
          ..write('id: $id, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('style: $style, ')
          ..write('enabled: $enabled, ')
          ..write('phrase: $phrase')
          ..write(')'))
        .toString();
  }
}

class $CheersTable extends Cheers with TableInfo<$CheersTable, Cheer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _phraseIdMeta = const VerificationMeta(
    'phraseId',
  );
  @override
  late final GeneratedColumn<String> phraseId = GeneratedColumn<String>(
    'phrase_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customTextMeta = const VerificationMeta(
    'customText',
  );
  @override
  late final GeneratedColumn<String> customText = GeneratedColumn<String>(
    'custom_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CheerStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(CheerStatus.scheduled.name),
      ).withConverter<CheerStatus>($CheersTable.$converterstatus);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    phraseId,
    customText,
    scheduledAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cheers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Cheer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('phrase_id')) {
      context.handle(
        _phraseIdMeta,
        phraseId.isAcceptableOrUnknown(data['phrase_id']!, _phraseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_phraseIdMeta);
    }
    if (data.containsKey('custom_text')) {
      context.handle(
        _customTextMeta,
        customText.isAcceptableOrUnknown(data['custom_text']!, _customTextMeta),
      );
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Cheer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Cheer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      phraseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phrase_id'],
      )!,
      customText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_text'],
      ),
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_at'],
      )!,
      status: $CheersTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
    );
  }

  @override
  $CheersTable createAlias(String alias) {
    return $CheersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CheerStatus, String, String> $converterstatus =
      const EnumNameConverter<CheerStatus>(CheerStatus.values);
}

class Cheer extends DataClass implements Insertable<Cheer> {
  final int id;

  /// 문구 JSON의 `id`. 직접 쓴 문구는 `custom`.
  final String phraseId;

  /// 직접 쓴 문구. 문구를 고치거나 지워도 받은 응원이 남도록 복사해 둔다.
  final String? customText;
  final DateTime scheduledAt;
  final CheerStatus status;
  const Cheer({
    required this.id,
    required this.phraseId,
    this.customText,
    required this.scheduledAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['phrase_id'] = Variable<String>(phraseId);
    if (!nullToAbsent || customText != null) {
      map['custom_text'] = Variable<String>(customText);
    }
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    {
      map['status'] = Variable<String>(
        $CheersTable.$converterstatus.toSql(status),
      );
    }
    return map;
  }

  CheersCompanion toCompanion(bool nullToAbsent) {
    return CheersCompanion(
      id: Value(id),
      phraseId: Value(phraseId),
      customText: customText == null && nullToAbsent
          ? const Value.absent()
          : Value(customText),
      scheduledAt: Value(scheduledAt),
      status: Value(status),
    );
  }

  factory Cheer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Cheer(
      id: serializer.fromJson<int>(json['id']),
      phraseId: serializer.fromJson<String>(json['phraseId']),
      customText: serializer.fromJson<String?>(json['customText']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      status: $CheersTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'phraseId': serializer.toJson<String>(phraseId),
      'customText': serializer.toJson<String?>(customText),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'status': serializer.toJson<String>(
        $CheersTable.$converterstatus.toJson(status),
      ),
    };
  }

  Cheer copyWith({
    int? id,
    String? phraseId,
    Value<String?> customText = const Value.absent(),
    DateTime? scheduledAt,
    CheerStatus? status,
  }) => Cheer(
    id: id ?? this.id,
    phraseId: phraseId ?? this.phraseId,
    customText: customText.present ? customText.value : this.customText,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    status: status ?? this.status,
  );
  Cheer copyWithCompanion(CheersCompanion data) {
    return Cheer(
      id: data.id.present ? data.id.value : this.id,
      phraseId: data.phraseId.present ? data.phraseId.value : this.phraseId,
      customText: data.customText.present
          ? data.customText.value
          : this.customText,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Cheer(')
          ..write('id: $id, ')
          ..write('phraseId: $phraseId, ')
          ..write('customText: $customText, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, phraseId, customText, scheduledAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Cheer &&
          other.id == this.id &&
          other.phraseId == this.phraseId &&
          other.customText == this.customText &&
          other.scheduledAt == this.scheduledAt &&
          other.status == this.status);
}

class CheersCompanion extends UpdateCompanion<Cheer> {
  final Value<int> id;
  final Value<String> phraseId;
  final Value<String?> customText;
  final Value<DateTime> scheduledAt;
  final Value<CheerStatus> status;
  const CheersCompanion({
    this.id = const Value.absent(),
    this.phraseId = const Value.absent(),
    this.customText = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.status = const Value.absent(),
  });
  CheersCompanion.insert({
    this.id = const Value.absent(),
    required String phraseId,
    this.customText = const Value.absent(),
    required DateTime scheduledAt,
    this.status = const Value.absent(),
  }) : phraseId = Value(phraseId),
       scheduledAt = Value(scheduledAt);
  static Insertable<Cheer> custom({
    Expression<int>? id,
    Expression<String>? phraseId,
    Expression<String>? customText,
    Expression<DateTime>? scheduledAt,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (phraseId != null) 'phrase_id': phraseId,
      if (customText != null) 'custom_text': customText,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (status != null) 'status': status,
    });
  }

  CheersCompanion copyWith({
    Value<int>? id,
    Value<String>? phraseId,
    Value<String?>? customText,
    Value<DateTime>? scheduledAt,
    Value<CheerStatus>? status,
  }) {
    return CheersCompanion(
      id: id ?? this.id,
      phraseId: phraseId ?? this.phraseId,
      customText: customText ?? this.customText,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (phraseId.present) {
      map['phrase_id'] = Variable<String>(phraseId.value);
    }
    if (customText.present) {
      map['custom_text'] = Variable<String>(customText.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $CheersTable.$converterstatus.toSql(status.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheersCompanion(')
          ..write('id: $id, ')
          ..write('phraseId: $phraseId, ')
          ..write('customText: $customText, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class $ReactionsTable extends Reactions
    with TableInfo<$ReactionsTable, Reaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cheerIdMeta = const VerificationMeta(
    'cheerId',
  );
  @override
  late final GeneratedColumn<int> cheerId = GeneratedColumn<int>(
    'cheer_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cheers (id)',
    ),
  );
  static const VerificationMeta _likedMeta = const VerificationMeta('liked');
  @override
  late final GeneratedColumn<bool> liked = GeneratedColumn<bool>(
    'liked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("liked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _replyMeta = const VerificationMeta('reply');
  @override
  late final GeneratedColumn<String> reply = GeneratedColumn<String>(
    'reply',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [cheerId, liked, reply];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cheer_id')) {
      context.handle(
        _cheerIdMeta,
        cheerId.isAcceptableOrUnknown(data['cheer_id']!, _cheerIdMeta),
      );
    }
    if (data.containsKey('liked')) {
      context.handle(
        _likedMeta,
        liked.isAcceptableOrUnknown(data['liked']!, _likedMeta),
      );
    }
    if (data.containsKey('reply')) {
      context.handle(
        _replyMeta,
        reply.isAcceptableOrUnknown(data['reply']!, _replyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cheerId};
  @override
  Reaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reaction(
      cheerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cheer_id'],
      )!,
      liked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}liked'],
      )!,
      reply: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply'],
      ),
    );
  }

  @override
  $ReactionsTable createAlias(String alias) {
    return $ReactionsTable(attachedDatabase, alias);
  }
}

class Reaction extends DataClass implements Insertable<Reaction> {
  final int cheerId;
  final bool liked;
  final String? reply;
  const Reaction({required this.cheerId, required this.liked, this.reply});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cheer_id'] = Variable<int>(cheerId);
    map['liked'] = Variable<bool>(liked);
    if (!nullToAbsent || reply != null) {
      map['reply'] = Variable<String>(reply);
    }
    return map;
  }

  ReactionsCompanion toCompanion(bool nullToAbsent) {
    return ReactionsCompanion(
      cheerId: Value(cheerId),
      liked: Value(liked),
      reply: reply == null && nullToAbsent
          ? const Value.absent()
          : Value(reply),
    );
  }

  factory Reaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reaction(
      cheerId: serializer.fromJson<int>(json['cheerId']),
      liked: serializer.fromJson<bool>(json['liked']),
      reply: serializer.fromJson<String?>(json['reply']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cheerId': serializer.toJson<int>(cheerId),
      'liked': serializer.toJson<bool>(liked),
      'reply': serializer.toJson<String?>(reply),
    };
  }

  Reaction copyWith({
    int? cheerId,
    bool? liked,
    Value<String?> reply = const Value.absent(),
  }) => Reaction(
    cheerId: cheerId ?? this.cheerId,
    liked: liked ?? this.liked,
    reply: reply.present ? reply.value : this.reply,
  );
  Reaction copyWithCompanion(ReactionsCompanion data) {
    return Reaction(
      cheerId: data.cheerId.present ? data.cheerId.value : this.cheerId,
      liked: data.liked.present ? data.liked.value : this.liked,
      reply: data.reply.present ? data.reply.value : this.reply,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reaction(')
          ..write('cheerId: $cheerId, ')
          ..write('liked: $liked, ')
          ..write('reply: $reply')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cheerId, liked, reply);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reaction &&
          other.cheerId == this.cheerId &&
          other.liked == this.liked &&
          other.reply == this.reply);
}

class ReactionsCompanion extends UpdateCompanion<Reaction> {
  final Value<int> cheerId;
  final Value<bool> liked;
  final Value<String?> reply;
  const ReactionsCompanion({
    this.cheerId = const Value.absent(),
    this.liked = const Value.absent(),
    this.reply = const Value.absent(),
  });
  ReactionsCompanion.insert({
    this.cheerId = const Value.absent(),
    this.liked = const Value.absent(),
    this.reply = const Value.absent(),
  });
  static Insertable<Reaction> custom({
    Expression<int>? cheerId,
    Expression<bool>? liked,
    Expression<String>? reply,
  }) {
    return RawValuesInsertable({
      if (cheerId != null) 'cheer_id': cheerId,
      if (liked != null) 'liked': liked,
      if (reply != null) 'reply': reply,
    });
  }

  ReactionsCompanion copyWith({
    Value<int>? cheerId,
    Value<bool>? liked,
    Value<String?>? reply,
  }) {
    return ReactionsCompanion(
      cheerId: cheerId ?? this.cheerId,
      liked: liked ?? this.liked,
      reply: reply ?? this.reply,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cheerId.present) {
      map['cheer_id'] = Variable<int>(cheerId.value);
    }
    if (liked.present) {
      map['liked'] = Variable<bool>(liked.value);
    }
    if (reply.present) {
      map['reply'] = Variable<String>(reply.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReactionsCompanion(')
          ..write('cheerId: $cheerId, ')
          ..write('liked: $liked, ')
          ..write('reply: $reply')
          ..write(')'))
        .toString();
  }
}

class $XpGrantsTable extends XpGrants with TableInfo<$XpGrantsTable, XpGrant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XpGrantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cheerIdMeta = const VerificationMeta(
    'cheerId',
  );
  @override
  late final GeneratedColumn<int> cheerId = GeneratedColumn<int>(
    'cheer_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cheers (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<XpKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<XpKind>($XpGrantsTable.$converterkind);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grantedAtMeta = const VerificationMeta(
    'grantedAt',
  );
  @override
  late final GeneratedColumn<DateTime> grantedAt = GeneratedColumn<DateTime>(
    'granted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, cheerId, kind, amount, grantedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xp_grants';
  @override
  VerificationContext validateIntegrity(
    Insertable<XpGrant> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('cheer_id')) {
      context.handle(
        _cheerIdMeta,
        cheerId.isAcceptableOrUnknown(data['cheer_id']!, _cheerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cheerIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('granted_at')) {
      context.handle(
        _grantedAtMeta,
        grantedAt.isAcceptableOrUnknown(data['granted_at']!, _grantedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_grantedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {cheerId, kind},
  ];
  @override
  XpGrant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XpGrant(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cheerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cheer_id'],
      )!,
      kind: $XpGrantsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      grantedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}granted_at'],
      )!,
    );
  }

  @override
  $XpGrantsTable createAlias(String alias) {
    return $XpGrantsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<XpKind, String, String> $converterkind =
      const EnumNameConverter<XpKind>(XpKind.values);
}

class XpGrant extends DataClass implements Insertable<XpGrant> {
  final int id;
  final int cheerId;
  final XpKind kind;
  final int amount;
  final DateTime grantedAt;
  const XpGrant({
    required this.id,
    required this.cheerId,
    required this.kind,
    required this.amount,
    required this.grantedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['cheer_id'] = Variable<int>(cheerId);
    {
      map['kind'] = Variable<String>($XpGrantsTable.$converterkind.toSql(kind));
    }
    map['amount'] = Variable<int>(amount);
    map['granted_at'] = Variable<DateTime>(grantedAt);
    return map;
  }

  XpGrantsCompanion toCompanion(bool nullToAbsent) {
    return XpGrantsCompanion(
      id: Value(id),
      cheerId: Value(cheerId),
      kind: Value(kind),
      amount: Value(amount),
      grantedAt: Value(grantedAt),
    );
  }

  factory XpGrant.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XpGrant(
      id: serializer.fromJson<int>(json['id']),
      cheerId: serializer.fromJson<int>(json['cheerId']),
      kind: $XpGrantsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      amount: serializer.fromJson<int>(json['amount']),
      grantedAt: serializer.fromJson<DateTime>(json['grantedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cheerId': serializer.toJson<int>(cheerId),
      'kind': serializer.toJson<String>(
        $XpGrantsTable.$converterkind.toJson(kind),
      ),
      'amount': serializer.toJson<int>(amount),
      'grantedAt': serializer.toJson<DateTime>(grantedAt),
    };
  }

  XpGrant copyWith({
    int? id,
    int? cheerId,
    XpKind? kind,
    int? amount,
    DateTime? grantedAt,
  }) => XpGrant(
    id: id ?? this.id,
    cheerId: cheerId ?? this.cheerId,
    kind: kind ?? this.kind,
    amount: amount ?? this.amount,
    grantedAt: grantedAt ?? this.grantedAt,
  );
  XpGrant copyWithCompanion(XpGrantsCompanion data) {
    return XpGrant(
      id: data.id.present ? data.id.value : this.id,
      cheerId: data.cheerId.present ? data.cheerId.value : this.cheerId,
      kind: data.kind.present ? data.kind.value : this.kind,
      amount: data.amount.present ? data.amount.value : this.amount,
      grantedAt: data.grantedAt.present ? data.grantedAt.value : this.grantedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XpGrant(')
          ..write('id: $id, ')
          ..write('cheerId: $cheerId, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('grantedAt: $grantedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, cheerId, kind, amount, grantedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XpGrant &&
          other.id == this.id &&
          other.cheerId == this.cheerId &&
          other.kind == this.kind &&
          other.amount == this.amount &&
          other.grantedAt == this.grantedAt);
}

class XpGrantsCompanion extends UpdateCompanion<XpGrant> {
  final Value<int> id;
  final Value<int> cheerId;
  final Value<XpKind> kind;
  final Value<int> amount;
  final Value<DateTime> grantedAt;
  const XpGrantsCompanion({
    this.id = const Value.absent(),
    this.cheerId = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.grantedAt = const Value.absent(),
  });
  XpGrantsCompanion.insert({
    this.id = const Value.absent(),
    required int cheerId,
    required XpKind kind,
    required int amount,
    required DateTime grantedAt,
  }) : cheerId = Value(cheerId),
       kind = Value(kind),
       amount = Value(amount),
       grantedAt = Value(grantedAt);
  static Insertable<XpGrant> custom({
    Expression<int>? id,
    Expression<int>? cheerId,
    Expression<String>? kind,
    Expression<int>? amount,
    Expression<DateTime>? grantedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cheerId != null) 'cheer_id': cheerId,
      if (kind != null) 'kind': kind,
      if (amount != null) 'amount': amount,
      if (grantedAt != null) 'granted_at': grantedAt,
    });
  }

  XpGrantsCompanion copyWith({
    Value<int>? id,
    Value<int>? cheerId,
    Value<XpKind>? kind,
    Value<int>? amount,
    Value<DateTime>? grantedAt,
  }) {
    return XpGrantsCompanion(
      id: id ?? this.id,
      cheerId: cheerId ?? this.cheerId,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      grantedAt: grantedAt ?? this.grantedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cheerId.present) {
      map['cheer_id'] = Variable<int>(cheerId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $XpGrantsTable.$converterkind.toSql(kind.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (grantedAt.present) {
      map['granted_at'] = Variable<DateTime>(grantedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XpGrantsCompanion(')
          ..write('id: $id, ')
          ..write('cheerId: $cheerId, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('grantedAt: $grantedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UserSettingsTable userSettings = $UserSettingsTable(this);
  late final $NotificationSettingsTable notificationSettings =
      $NotificationSettingsTable(this);
  late final $CheersTable cheers = $CheersTable(this);
  late final $ReactionsTable reactions = $ReactionsTable(this);
  late final $XpGrantsTable xpGrants = $XpGrantsTable(this);
  late final Index cheersStatusScheduledAt = Index(
    'cheers_status_scheduled_at',
    'CREATE INDEX cheers_status_scheduled_at ON cheers (status, scheduled_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userSettings,
    notificationSettings,
    cheers,
    reactions,
    xpGrants,
    cheersStatusScheduledAt,
  ];
}

typedef $$UserSettingsTableCreateCompanionBuilder =
    UserSettingsCompanion Function({
      Value<int> id,
      Value<NotificationMode> notificationMode,
    });
typedef $$UserSettingsTableUpdateCompanionBuilder =
    UserSettingsCompanion Function({
      Value<int> id,
      Value<NotificationMode> notificationMode,
    });

class $$UserSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<NotificationMode, NotificationMode, String>
  get notificationMode => $composableBuilder(
    column: $table.notificationMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$UserSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationMode => $composableBuilder(
    column: $table.notificationMode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserSettingsTable> {
  $$UserSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NotificationMode, String>
  get notificationMode => $composableBuilder(
    column: $table.notificationMode,
    builder: (column) => column,
  );
}

class $$UserSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserSettingsTable,
          UserSetting,
          $$UserSettingsTableFilterComposer,
          $$UserSettingsTableOrderingComposer,
          $$UserSettingsTableAnnotationComposer,
          $$UserSettingsTableCreateCompanionBuilder,
          $$UserSettingsTableUpdateCompanionBuilder,
          (
            UserSetting,
            BaseReferences<_$AppDatabase, $UserSettingsTable, UserSetting>,
          ),
          UserSetting,
          PrefetchHooks Function()
        > {
  $$UserSettingsTableTableManager(_$AppDatabase db, $UserSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<NotificationMode> notificationMode = const Value.absent(),
              }) => UserSettingsCompanion(
                id: id,
                notificationMode: notificationMode,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<NotificationMode> notificationMode = const Value.absent(),
              }) => UserSettingsCompanion.insert(
                id: id,
                notificationMode: notificationMode,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSettingsTable, UserSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserSettingsTable,
                    UserSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserSettingsTable,
      UserSetting,
      $$UserSettingsTableFilterComposer,
      $$UserSettingsTableOrderingComposer,
      $$UserSettingsTableAnnotationComposer,
      $$UserSettingsTableCreateCompanionBuilder,
      $$UserSettingsTableUpdateCompanionBuilder,
      (
        UserSetting,
        BaseReferences<_$AppDatabase, $UserSettingsTable, UserSetting>,
      ),
      UserSetting,
      PrefetchHooks Function()
    >;
typedef $$NotificationSettingsTableCreateCompanionBuilder =
    NotificationSettingsCompanion Function({
      Value<int> id,
      required int minuteOfDay,
      required CheerStyle style,
      Value<bool> enabled,
      Value<String?> phrase,
    });
typedef $$NotificationSettingsTableUpdateCompanionBuilder =
    NotificationSettingsCompanion Function({
      Value<int> id,
      Value<int> minuteOfDay,
      Value<CheerStyle> style,
      Value<bool> enabled,
      Value<String?> phrase,
    });

class $$NotificationSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationSettingsTable> {
  $$NotificationSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CheerStyle, CheerStyle, String> get style =>
      $composableBuilder(
        column: $table.style,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phrase => $composableBuilder(
    column: $table.phrase,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationSettingsTable> {
  $$NotificationSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get style => $composableBuilder(
    column: $table.style,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phrase => $composableBuilder(
    column: $table.phrase,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationSettingsTable> {
  $$NotificationSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get minuteOfDay => $composableBuilder(
    column: $table.minuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CheerStyle, String> get style =>
      $composableBuilder(column: $table.style, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => column);
}

class $$NotificationSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationSettingsTable,
          NotificationSetting,
          $$NotificationSettingsTableFilterComposer,
          $$NotificationSettingsTableOrderingComposer,
          $$NotificationSettingsTableAnnotationComposer,
          $$NotificationSettingsTableCreateCompanionBuilder,
          $$NotificationSettingsTableUpdateCompanionBuilder,
          (
            NotificationSetting,
            BaseReferences<
              _$AppDatabase,
              $NotificationSettingsTable,
              NotificationSetting
            >,
          ),
          NotificationSetting,
          PrefetchHooks Function()
        > {
  $$NotificationSettingsTableTableManager(
    _$AppDatabase db,
    $NotificationSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationSettingsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationSettingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> minuteOfDay = const Value.absent(),
                Value<CheerStyle> style = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> phrase = const Value.absent(),
              }) => NotificationSettingsCompanion(
                id: id,
                minuteOfDay: minuteOfDay,
                style: style,
                enabled: enabled,
                phrase: phrase,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int minuteOfDay,
                required CheerStyle style,
                Value<bool> enabled = const Value.absent(),
                Value<String?> phrase = const Value.absent(),
              }) => NotificationSettingsCompanion.insert(
                id: id,
                minuteOfDay: minuteOfDay,
                style: style,
                enabled: enabled,
                phrase: phrase,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationSettingsTable, NotificationSetting>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $NotificationSettingsTable,
                    NotificationSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationSettingsTable,
      NotificationSetting,
      $$NotificationSettingsTableFilterComposer,
      $$NotificationSettingsTableOrderingComposer,
      $$NotificationSettingsTableAnnotationComposer,
      $$NotificationSettingsTableCreateCompanionBuilder,
      $$NotificationSettingsTableUpdateCompanionBuilder,
      (
        NotificationSetting,
        BaseReferences<
          _$AppDatabase,
          $NotificationSettingsTable,
          NotificationSetting
        >,
      ),
      NotificationSetting,
      PrefetchHooks Function()
    >;
typedef $$CheersTableCreateCompanionBuilder = CheersCompanion Function({
  Value<int> id,
  required String phraseId,
  Value<String?> customText,
  required DateTime scheduledAt,
  Value<CheerStatus> status,
});
typedef $$CheersTableUpdateCompanionBuilder = CheersCompanion Function({
  Value<int> id,
  Value<String> phraseId,
  Value<String?> customText,
  Value<DateTime> scheduledAt,
  Value<CheerStatus> status,
});

final class $$CheersTableReferences
    extends BaseReferences<_$AppDatabase, $CheersTable, Cheer> {
  $$CheersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ReactionsTable, List<Reaction>>
  _reactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reactions,
    aliasName: 'cheers__id__reactions__cheer_id',
  );

  $$ReactionsTableProcessedTableManager get reactionsRefs {
    final manager = $$ReactionsTableTableManager(
      $_db,
      $_db.reactions,
    ).filter((f) => f.cheerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_reactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$XpGrantsTable, List<XpGrant>> _xpGrantsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.xpGrants,
    aliasName: 'cheers__id__xp_grants__cheer_id',
  );

  $$XpGrantsTableProcessedTableManager get xpGrantsRefs {
    final manager = $$XpGrantsTableTableManager(
      $_db,
      $_db.xpGrants,
    ).filter((f) => f.cheerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_xpGrantsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CheersTableFilterComposer
    extends Composer<_$AppDatabase, $CheersTable> {
  $$CheersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phraseId => $composableBuilder(
    column: $table.phraseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customText => $composableBuilder(
    column: $table.customText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CheerStatus, CheerStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> reactionsRefs(
    Expression<bool> Function($$ReactionsTableFilterComposer f) f,
  ) {
    final $$ReactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reactions,
      getReferencedColumn: (t) => t.cheerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReactionsTableFilterComposer(
            $db: $db,
            $table: $db.reactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> xpGrantsRefs(
    Expression<bool> Function($$XpGrantsTableFilterComposer f) f,
  ) {
    final $$XpGrantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.xpGrants,
      getReferencedColumn: (t) => t.cheerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$XpGrantsTableFilterComposer(
            $db: $db,
            $table: $db.xpGrants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CheersTableOrderingComposer
    extends Composer<_$AppDatabase, $CheersTable> {
  $$CheersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phraseId => $composableBuilder(
    column: $table.phraseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customText => $composableBuilder(
    column: $table.customText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheersTable> {
  $$CheersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get phraseId =>
      $composableBuilder(column: $table.phraseId, builder: (column) => column);

  GeneratedColumn<String> get customText => $composableBuilder(
    column: $table.customText,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CheerStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  Expression<T> reactionsRefs<T extends Object>(
    Expression<T> Function($$ReactionsTableAnnotationComposer a) f,
  ) {
    final $$ReactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reactions,
      getReferencedColumn: (t) => t.cheerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.reactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> xpGrantsRefs<T extends Object>(
    Expression<T> Function($$XpGrantsTableAnnotationComposer a) f,
  ) {
    final $$XpGrantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.xpGrants,
      getReferencedColumn: (t) => t.cheerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$XpGrantsTableAnnotationComposer(
            $db: $db,
            $table: $db.xpGrants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CheersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheersTable,
          Cheer,
          $$CheersTableFilterComposer,
          $$CheersTableOrderingComposer,
          $$CheersTableAnnotationComposer,
          $$CheersTableCreateCompanionBuilder,
          $$CheersTableUpdateCompanionBuilder,
          (Cheer, $$CheersTableReferences),
          Cheer,
          PrefetchHooks Function({bool reactionsRefs, bool xpGrantsRefs})
        > {
  $$CheersTableTableManager(_$AppDatabase db, $CheersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> phraseId = const Value.absent(),
                Value<String?> customText = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<CheerStatus> status = const Value.absent(),
              }) => CheersCompanion(
                id: id,
                phraseId: phraseId,
                customText: customText,
                scheduledAt: scheduledAt,
                status: status,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String phraseId,
                Value<String?> customText = const Value.absent(),
                required DateTime scheduledAt,
                Value<CheerStatus> status = const Value.absent(),
              }) => CheersCompanion.insert(
                id: id,
                phraseId: phraseId,
                customText: customText,
                scheduledAt: scheduledAt,
                status: status,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheersTable, Cheer>(table),
                  $$CheersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({reactionsRefs = false, xpGrantsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (reactionsRefs) db.reactions,
                    if (xpGrantsRefs) db.xpGrants,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (reactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Cheer,
                          $CheersTable,
                          Reaction,
                          $ReactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CheersTableReferences
                              ._reactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CheersTableReferences(
                                db,
                                table,
                                p0,
                              ).reactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'cheer_id',
                          typedResults: items,
                        ),
                      if (xpGrantsRefs)
                        await $_getPrefetchedDataByColumns<
                          Cheer,
                          $CheersTable,
                          XpGrant,
                          $XpGrantsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CheersTableReferences
                              ._xpGrantsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CheersTableReferences(
                                db,
                                table,
                                p0,
                              ).xpGrantsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'cheer_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CheersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheersTable,
      Cheer,
      $$CheersTableFilterComposer,
      $$CheersTableOrderingComposer,
      $$CheersTableAnnotationComposer,
      $$CheersTableCreateCompanionBuilder,
      $$CheersTableUpdateCompanionBuilder,
      (Cheer, $$CheersTableReferences),
      Cheer,
      PrefetchHooks Function({bool reactionsRefs, bool xpGrantsRefs})
    >;
typedef $$ReactionsTableCreateCompanionBuilder = ReactionsCompanion Function({
  Value<int> cheerId,
  Value<bool> liked,
  Value<String?> reply,
});
typedef $$ReactionsTableUpdateCompanionBuilder = ReactionsCompanion Function({
  Value<int> cheerId,
  Value<bool> liked,
  Value<String?> reply,
});

final class $$ReactionsTableReferences
    extends BaseReferences<_$AppDatabase, $ReactionsTable, Reaction> {
  $$ReactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CheersTable _cheerIdTable(_$AppDatabase db) =>
      db.cheers.createAlias('reactions__cheer_id__cheers__id');

  $$CheersTableProcessedTableManager get cheerId {
    final $_column = $_itemColumn<int>('cheer_id')!;

    final manager = $$CheersTableTableManager(
      $_db,
      $_db.cheers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cheerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReactionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<bool> get liked => $composableBuilder(
    column: $table.liked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnFilters(column),
  );

  $$CheersTableFilterComposer get cheerId {
    final $$CheersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableFilterComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<bool> get liked => $composableBuilder(
    column: $table.liked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnOrderings(column),
  );

  $$CheersTableOrderingComposer get cheerId {
    final $$CheersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableOrderingComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<bool> get liked =>
      $composableBuilder(column: $table.liked, builder: (column) => column);

  GeneratedColumn<String> get reply =>
      $composableBuilder(column: $table.reply, builder: (column) => column);

  $$CheersTableAnnotationComposer get cheerId {
    final $$CheersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableAnnotationComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReactionsTable,
          Reaction,
          $$ReactionsTableFilterComposer,
          $$ReactionsTableOrderingComposer,
          $$ReactionsTableAnnotationComposer,
          $$ReactionsTableCreateCompanionBuilder,
          $$ReactionsTableUpdateCompanionBuilder,
          (Reaction, $$ReactionsTableReferences),
          Reaction,
          PrefetchHooks Function({bool cheerId})
        > {
  $$ReactionsTableTableManager(_$AppDatabase db, $ReactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> cheerId = const Value.absent(),
                Value<bool> liked = const Value.absent(),
                Value<String?> reply = const Value.absent(),
              }) => ReactionsCompanion(
                cheerId: cheerId,
                liked: liked,
                reply: reply,
              ),
          createCompanionCallback:
              ({
                Value<int> cheerId = const Value.absent(),
                Value<bool> liked = const Value.absent(),
                Value<String?> reply = const Value.absent(),
              }) => ReactionsCompanion.insert(
                cheerId: cheerId,
                liked: liked,
                reply: reply,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReactionsTable, Reaction>(table),
                  $$ReactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cheerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cheerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cheerId,
                        referencedTable: $$ReactionsTableReferences
                            ._cheerIdTable(db),
                        referencedColumn: $$ReactionsTableReferences
                            ._cheerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReactionsTable,
      Reaction,
      $$ReactionsTableFilterComposer,
      $$ReactionsTableOrderingComposer,
      $$ReactionsTableAnnotationComposer,
      $$ReactionsTableCreateCompanionBuilder,
      $$ReactionsTableUpdateCompanionBuilder,
      (Reaction, $$ReactionsTableReferences),
      Reaction,
      PrefetchHooks Function({bool cheerId})
    >;
typedef $$XpGrantsTableCreateCompanionBuilder = XpGrantsCompanion Function({
  Value<int> id,
  required int cheerId,
  required XpKind kind,
  required int amount,
  required DateTime grantedAt,
});
typedef $$XpGrantsTableUpdateCompanionBuilder = XpGrantsCompanion Function({
  Value<int> id,
  Value<int> cheerId,
  Value<XpKind> kind,
  Value<int> amount,
  Value<DateTime> grantedAt,
});

final class $$XpGrantsTableReferences
    extends BaseReferences<_$AppDatabase, $XpGrantsTable, XpGrant> {
  $$XpGrantsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CheersTable _cheerIdTable(_$AppDatabase db) =>
      db.cheers.createAlias('xp_grants__cheer_id__cheers__id');

  $$CheersTableProcessedTableManager get cheerId {
    final $_column = $_itemColumn<int>('cheer_id')!;

    final manager = $$CheersTableTableManager(
      $_db,
      $_db.cheers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cheerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$XpGrantsTableFilterComposer
    extends Composer<_$AppDatabase, $XpGrantsTable> {
  $$XpGrantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<XpKind, XpKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get grantedAt => $composableBuilder(
    column: $table.grantedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CheersTableFilterComposer get cheerId {
    final $$CheersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableFilterComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XpGrantsTableOrderingComposer
    extends Composer<_$AppDatabase, $XpGrantsTable> {
  $$XpGrantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get grantedAt => $composableBuilder(
    column: $table.grantedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CheersTableOrderingComposer get cheerId {
    final $$CheersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableOrderingComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XpGrantsTableAnnotationComposer
    extends Composer<_$AppDatabase, $XpGrantsTable> {
  $$XpGrantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<XpKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get grantedAt =>
      $composableBuilder(column: $table.grantedAt, builder: (column) => column);

  $$CheersTableAnnotationComposer get cheerId {
    final $$CheersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cheerId,
      referencedTable: $db.cheers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CheersTableAnnotationComposer(
            $db: $db,
            $table: $db.cheers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XpGrantsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $XpGrantsTable,
          XpGrant,
          $$XpGrantsTableFilterComposer,
          $$XpGrantsTableOrderingComposer,
          $$XpGrantsTableAnnotationComposer,
          $$XpGrantsTableCreateCompanionBuilder,
          $$XpGrantsTableUpdateCompanionBuilder,
          (XpGrant, $$XpGrantsTableReferences),
          XpGrant,
          PrefetchHooks Function({bool cheerId})
        > {
  $$XpGrantsTableTableManager(_$AppDatabase db, $XpGrantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$XpGrantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$XpGrantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$XpGrantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cheerId = const Value.absent(),
                Value<XpKind> kind = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> grantedAt = const Value.absent(),
              }) => XpGrantsCompanion(
                id: id,
                cheerId: cheerId,
                kind: kind,
                amount: amount,
                grantedAt: grantedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int cheerId,
                required XpKind kind,
                required int amount,
                required DateTime grantedAt,
              }) => XpGrantsCompanion.insert(
                id: id,
                cheerId: cheerId,
                kind: kind,
                amount: amount,
                grantedAt: grantedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$XpGrantsTable, XpGrant>(table),
                  $$XpGrantsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cheerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cheerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cheerId,
                        referencedTable: $$XpGrantsTableReferences
                            ._cheerIdTable(db),
                        referencedColumn: $$XpGrantsTableReferences
                            ._cheerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$XpGrantsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $XpGrantsTable,
      XpGrant,
      $$XpGrantsTableFilterComposer,
      $$XpGrantsTableOrderingComposer,
      $$XpGrantsTableAnnotationComposer,
      $$XpGrantsTableCreateCompanionBuilder,
      $$XpGrantsTableUpdateCompanionBuilder,
      (XpGrant, $$XpGrantsTableReferences),
      XpGrant,
      PrefetchHooks Function({bool cheerId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UserSettingsTableTableManager get userSettings =>
      $$UserSettingsTableTableManager(_db, _db.userSettings);
  $$NotificationSettingsTableTableManager get notificationSettings =>
      $$NotificationSettingsTableTableManager(_db, _db.notificationSettings);
  $$CheersTableTableManager get cheers =>
      $$CheersTableTableManager(_db, _db.cheers);
  $$ReactionsTableTableManager get reactions =>
      $$ReactionsTableTableManager(_db, _db.reactions);
  $$XpGrantsTableTableManager get xpGrants =>
      $$XpGrantsTableTableManager(_db, _db.xpGrants);
}
