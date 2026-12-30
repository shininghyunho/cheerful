import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../data/database/enums.dart';
import '../data/phrases/cheer_phrase.dart';
import '../data/phrases/phrase_picker.dart';
import 'notification_gateway.dart';

/// 앞으로 며칠치 알림을 예약해 둘지.
///
/// Android는 앱 하나의 알람을 500개로 제한한다. 하루 3개이므로 90일이면 270개다.
const scheduleDays = 90;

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

  /// 앱을 열 때마다 부른다. 지난 예약을 sent로 바꾸고 [scheduleDays]일치를 채운다.
  Future<void> sync() => _runInOrder(() => _sync());

  /// 설정을 바꾼 뒤 부른다. 발송 전 예약을 버리고 다시 예약한다.
  ///
  /// [slot]을 넘기면 그 시간대의 예약만 바꾼다.
  Future<void> reschedule({TimeSlot? slot}) => _runInOrder(
    () => _sync(discard: slot == null ? TimeSlot.values : [slot]),
  );

  /// 지난 예약을 sent로 바꾸기만 한다. 기기 알림을 점검하는 [sync]는 화면을
  /// 잠시 멈추게 하므로, 화면을 옮길 때는 이 메서드를 쓴다.
  Future<void> markSent() => _markSent(_now());

  /// 앱 실행과 복귀가 겹쳐도 중복 예약하지 않도록 한 번에 하나씩 실행한다.
  Future<void> _runInOrder(Future<void> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _sync({List<TimeSlot> discard = const []}) async {
    final phrases = await _loadPhrases();
    final now = _now();

    await _db.transaction(() async {
      await _markSent(now);
      if (discard.isNotEmpty) {
        await (_db.delete(_db.cheers)..where(
              (t) =>
                  t.status.equalsValue(CheerStatus.scheduled) &
                  t.slot.isInValues(discard),
            ))
            .go();
      }
      await _fill(phrases, now, changed: discard);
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

  Future<void> _fill(
    List<CheerPhrase> phrases,
    DateTime now, {
    required List<TimeSlot> changed,
  }) async {
    final setting = await _db.select(_db.userSettings).getSingleOrNull();
    if (setting == null) return; // 온보딩 전

    final today = DateTime(now.year, now.month, now.day);
    final existing = await (_db.select(
      _db.cheers,
    )..where((t) => t.scheduledAt.isBiggerOrEqualValue(today))).get();
    // 설정을 바꾼 시간대는 오늘 이미 받았어도 새 시간이 남아 있으면 또 보낸다.
    final filled = {
      for (final c in existing)
        if (c.status == CheerStatus.scheduled || !changed.contains(c.slot))
          (_dateOf(c.scheduledAt), c.slot),
    };
    final lastUsedAt = await _db.lastUsedAtByPhrase();
    final slots = await (_db.select(
      _db.notificationSettings,
    )..where((t) => t.enabled)).get();
    final end = DateTime(
      now.year,
      now.month,
      now.day + scheduleDays,
      now.hour,
      now.minute,
      now.second,
    );

    for (var day = 0; day <= scheduleDays; day++) {
      for (final slot in slots) {
        final at = DateTime(
          now.year,
          now.month,
          now.day + day,
          slot.minuteOfDay ~/ 60,
          slot.minuteOfDay % 60,
        );
        if (!at.isAfter(now) || at.isAfter(end)) continue;
        // 이미 채워진 날짜와 시간대에는 중복으로 예약하지 않는다.
        if (!filled.add((_dateOf(at), slot.slot))) continue;

        final phrase = pickPhrase(
          phrases: phrases,
          style: setting.style,
          slot: slot.slot,
          scheduledAt: at,
          lastUsedAt: lastUsedAt,
          random: _random,
        );
        lastUsedAt[phrase.id] = at;
        await _db
            .into(_db.cheers)
            .insert(
              CheersCompanion.insert(
                phraseId: phrase.id,
                slot: slot.slot,
                scheduledAt: at,
              ),
            );
      }
    }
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
    final registered = await _gateway.registeredCheerIds([
      for (final c in upcoming) c.id,
    ]);
    final textById = {for (final p in phrases) p.id: p.text};
    for (final c in upcoming) {
      final text = textById[c.phraseId];
      if (text == null || registered.contains(c.id)) continue;
      if (!c.scheduledAt.isAfter(_now())) continue;
      await _gateway.schedule(cheerId: c.id, text: text, at: c.scheduledAt);
    }
  }

  static DateTime _dateOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

final cheerSchedulerProvider = Provider<CheerScheduler>(
  (ref) => CheerScheduler(
    db: ref.watch(databaseProvider),
    gateway: ref.watch(notificationGatewayProvider),
    loadPhrases: () => ref.read(phrasesProvider.future),
  ),
);
