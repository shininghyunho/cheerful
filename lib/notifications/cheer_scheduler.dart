import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/day_part.dart';
import '../data/database/app_database.dart';
import '../data/database/enums.dart';
import '../data/phrases/cheer_phrase.dart';
import '../data/phrases/phrase_picker.dart';
import 'notification_gateway.dart';

/// 앞으로 며칠치 알림을 예약해 둘지. 알림이 많으면 [_maxScheduled]에 맞춰 줄인다.
const scheduleDays = 90;

/// 한 번에 예약해 두는 최대 개수. Android는 앱 하나의 알람을 500개로 제한한다.
const _maxScheduled = 450;

/// 하루에 받을 수 있는 최대 알림 수.
const maxAlarms = 10;

/// DB의 응원 예약과 기기의 알림 예약을 맞춘다.
class CheerScheduler {
  CheerScheduler({
    required this._db,
    required this._gateway,
    required this._loadPhrases,
    DateTime Function()? now,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random();

  final AppDatabase _db;
  final NotificationGateway _gateway;
  final Future<List<CheerPhrase>> Function() _loadPhrases;
  final DateTime Function() _now;
  final Random _random;

  Future<void> _last = Future.value();
  Future<void>? _waiting;

  /// 앱을 열 때와 설정을 바꾼 뒤에 부른다. 지난 예약을 sent로 바꾸고, 설정과
  /// 맞지 않는 예약을 지운 다음 예약을 채운다.
  ///
  /// 겹쳐 불러도 중복 예약하지 않도록 한 번에 하나씩 실행한다. 시간을 연달아
  /// 바꿀 때 매번 다시 예약하지 않도록, 아직 시작하지 않은 실행은 함께 쓴다.
  Future<void> sync() => _waiting ??= _start();

  Future<void> _start() {
    final result = _last.then((_) {
      _waiting = null;
      return _sync();
    });
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// 지난 예약을 sent로 바꾸기만 한다. 기기 알림을 점검하는 [sync]는 화면을
  /// 잠시 멈추게 하므로, 화면을 옮길 때는 이 메서드를 쓴다.
  Future<void> markSent() => _markSent(_now());

  Future<void> _sync() async {
    final phrases = await _loadPhrases();
    final now = _now();

    await _db.transaction(() async {
      await _markSent(now);
      final onboarded = await _db.select(_db.userSettings).getSingleOrNull();
      if (onboarded != null) await _fill(phrases, now);
    });
    await _applyToDevice(phrases);
  }

  Future<void> _markSent(DateTime now) =>
      (_db.update(_db.cheers)..where(
            (t) =>
                t.status.equalsValue(CheerStatus.scheduled) &
                t.scheduledAt.isSmallerOrEqualValue(now),
          ))
          .write(const CheersCompanion(status: Value(CheerStatus.sent)));

  Future<void> _fill(List<CheerPhrase> phrases, DateTime now) async {
    final alarmByTime = await _alarmByTime(now);

    // 시각과 스타일(또는 직접 쓴 문구)이 설정과 맞는 예약은 남기고 나머지는 지운다.
    final styleById = {for (final p in phrases) p.id: p.style};
    bool matches(Cheer c, NotificationSetting? alarm) => switch (alarm) {
      null => false,
      NotificationSetting(:final phrase?) => c.customText == phrase,
      _ => c.customText == null && styleById[c.phraseId] == alarm.style,
    };
    final scheduled = await (_db.select(
      _db.cheers,
    )..where((t) => t.status.equalsValue(CheerStatus.scheduled))).get();
    final filled = <DateTime>{};
    final outdated = [
      for (final c in scheduled)
        if (!matches(c, alarmByTime[c.scheduledAt]) ||
            !filled.add(c.scheduledAt))
          c.id,
    ];
    await (_db.delete(_db.cheers)..where((t) => t.id.isIn(outdated))).go();

    final usedAt = await _db.usedAtByPhrase(now.subtract(reuseInterval));
    for (final MapEntry(key: at, value: alarm) in alarmByTime.entries) {
      if (filled.contains(at)) continue;
      if (alarm.phrase case final text?) {
        await _db
            .into(_db.cheers)
            .insert(
              CheersCompanion.insert(
                phraseId: 'custom',
                customText: Value(text),
                scheduledAt: at,
              ),
            );
        continue;
      }
      final phrase = pickPhrase(
        phrases: phrases,
        style: alarm.style,
        slot: switch (DayPart.at(at)) {
          DayPart.morning => TimeSlot.morning,
          DayPart.noon => TimeSlot.afternoon,
          DayPart.evening => TimeSlot.night,
        },
        scheduledAt: at,
        usedAt: usedAt,
        random: _random,
      );
      (usedAt[phrase.id] ??= []).add(at);
      await _db
          .into(_db.cheers)
          .insert(CheersCompanion.insert(phraseId: phrase.id, scheduledAt: at));
    }
  }

  /// 앞으로 최대 [scheduleDays]일 동안 알림이 울릴 시각과 그때의 알림 설정.
  Future<Map<DateTime, NotificationSetting>> _alarmByTime(DateTime now) async {
    final alarms =
        await (_db.select(_db.notificationSettings)
              ..where((t) => t.enabled)
              ..orderBy([(t) => OrderingTerm(expression: t.minuteOfDay)]))
            .get();
    // 5개까지는 90일치, 10개면 45일치다.
    final days = min(scheduleDays, _maxScheduled ~/ max(alarms.length, 1));
    final end = DateTime(
      now.year,
      now.month,
      now.day + days,
      now.hour,
      now.minute,
      now.second,
    );
    final alarmByTime = <DateTime, NotificationSetting>{};
    for (var day = 0; day <= days; day++) {
      for (final alarm in alarms) {
        final at = DateTime(
          now.year,
          now.month,
          now.day + day,
          alarm.minuteOfDay ~/ 60,
          alarm.minuteOfDay % 60,
        );
        if (at.isAfter(now) && !at.isAfter(end)) alarmByTime[at] = alarm;
      }
    }
    return alarmByTime;
  }

  Future<void> _applyToDevice(List<CheerPhrase> phrases) async {
    final cheers = await (_db.select(
      _db.cheers,
    )..orderBy([(t) => OrderingTerm(expression: t.scheduledAt)])).get();

    // DB에서 지운 예약만 취소한다. sent 응원은 알림이 늦어져 아직 기기에
    // 남아 있을 수 있으므로 취소하지 않는다.
    final pending = await _gateway.pendingCheerIds();
    final removed = pending.difference({for (final c in cheers) c.id});
    if (removed.isNotEmpty && removed.length == pending.length) {
      await _gateway.cancelAllPending(); // 하나씩 취소하는 것보다 훨씬 빠르다.
    } else {
      for (final id in removed) {
        await _gateway.cancel(id);
      }
    }

    // 알림 하나를 등록하는 비용이 커서 기기에 없는 것만 등록한다. 도중에 앱이
    // 종료되어도 가까운 알림은 오도록 이른 시각부터 등록한다.
    final now = _now();
    final upcoming = [
      for (final c in cheers)
        if (c.status == CheerStatus.scheduled && c.scheduledAt.isAfter(now)) c,
    ];
    final settings = await _db.select(_db.userSettings).getSingleOrNull();
    final mode = settings?.notificationMode ?? NotificationMode.sound;
    final registered = await _gateway.registeredCheerIds([
      for (final c in upcoming) c.id,
    ], mode);
    final textById = {for (final p in phrases) p.id: p.text};
    for (final c in upcoming) {
      final text = c.customText ?? textById[c.phraseId];
      if (text == null || registered.contains(c.id)) continue;
      if (!c.scheduledAt.isAfter(_now())) continue;
      await _gateway.schedule(
        cheerId: c.id,
        text: text,
        at: c.scheduledAt,
        mode: mode,
      );
    }
  }
}

final cheerSchedulerProvider = Provider<CheerScheduler>(
  (ref) => CheerScheduler(
    db: ref.watch(databaseProvider),
    gateway: ref.watch(notificationGatewayProvider),
    loadPhrases: () => ref.read(phrasesProvider.future),
  ),
);
