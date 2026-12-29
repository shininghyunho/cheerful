import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../data/database/enums.dart';
import '../data/phrases/cheer_phrase.dart';
import '../data/phrases/phrase_picker.dart';
import 'notification_gateway.dart';

/// 앞으로 며칠치 알림을 예약해 둘지.
const scheduleDays = 14;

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

  /// 앱을 열 때마다 부른다. 지난 예약을 sent로 바꾸고 14일치를 채운다.
  Future<void> sync() => _runInOrder(() => _sync(discardScheduled: false));

  /// 스타일이나 알림 설정을 바꾼 뒤 부른다. 발송 전 예약을 버리고 다시 예약한다.
  Future<void> reschedule() => _runInOrder(() => _sync(discardScheduled: true));

  /// [delay] 뒤에 울리는 시험용 응원을 하나 추가한다. (임시, #5에서 삭제)
  Future<void> scheduleTest(Duration delay) => _runInOrder(() async {
    final phrases = await _loadPhrases();
    final phrase = phrases[_random.nextInt(phrases.length)];
    final at = _now().add(delay);
    final id = await _db
        .into(_db.cheers)
        .insert(
          CheersCompanion.insert(
            phraseId: phrase.id,
            slot: phrase.times.first,
            scheduledAt: at,
          ),
        );
    await _gateway.schedule(cheerId: id, text: phrase.text, at: at);
  });

  /// 앱 실행과 복귀가 겹쳐도 중복 예약하지 않도록 한 번에 하나씩 실행한다.
  Future<void> _runInOrder(Future<void> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _sync({required bool discardScheduled}) async {
    final phrases = await _loadPhrases();
    final now = _now();

    await _db.transaction(() async {
      await (_db.update(_db.cheers)..where(
            (t) =>
                t.status.equalsValue(CheerStatus.scheduled) &
                t.scheduledAt.isSmallerOrEqualValue(now),
          ))
          .write(const CheersCompanion(status: Value(CheerStatus.sent)));
      if (discardScheduled) {
        await (_db.delete(
          _db.cheers,
        )..where((t) => t.status.equalsValue(CheerStatus.scheduled))).go();
      }
      await _fill(phrases, now);
    });
    await _applyToDevice(phrases);
  }

  Future<void> _fill(List<CheerPhrase> phrases, DateTime now) async {
    final setting = await _db.select(_db.userSettings).getSingleOrNull();
    if (setting == null) return; // 온보딩 전

    final today = DateTime(now.year, now.month, now.day);
    final existing = await (_db.select(
      _db.cheers,
    )..where((t) => t.scheduledAt.isBiggerOrEqualValue(today))).get();
    final filled = {for (final c in existing) (_dateOf(c.scheduledAt), c.slot)};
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
        // 같은 날 같은 시간대의 응원은 하나만 보낸다.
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
    final cheers = await _db.select(_db.cheers).get();

    // DB에서 지운 예약만 취소한다. sent 응원은 알림이 늦어져 아직 기기에
    // 남아 있을 수 있으므로 취소하지 않는다.
    final knownIds = {for (final c in cheers) c.id};
    for (final id in await _gateway.pendingCheerIds()) {
      if (!knownIds.contains(id)) await _gateway.cancel(id);
    }

    // 앱 강제 종료나 백업 복원 후에는 기기의 알람이 사라졌는데도 예약 목록에는
    // 남아 있을 수 있다. 그래서 목록을 믿지 않고 매번 전부 다시 등록한다.
    final textById = {for (final p in phrases) p.id: p.text};
    for (final c in cheers) {
      final text = textById[c.phraseId];
      if (c.status != CheerStatus.scheduled || text == null) continue;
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
