import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/database/enums.dart';

/// 기기의 알림 기능. 테스트에서는 가짜 구현으로 바꾼다.
abstract interface class NotificationGateway {
  /// 앱이 켜져 있을 때 알림을 누르면 [onTap]에 응원 ID를 넘긴다.
  Future<void> initialize({required void Function(int cheerId) onTap});

  /// 종료된 앱이 알림을 눌러 실행되었으면 그 응원 ID, 아니면 null.
  Future<int?> launchCheerId();

  Future<bool> requestPermission();

  Future<bool> areNotificationsEnabled();

  /// 기기 설정에서 이 앱의 알림 화면을 연다.
  Future<void> openSystemSettings();

  /// 같은 [cheerId]로 다시 부르면 기존 예약을 대체한다.
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
    required NotificationMode mode,
  });

  /// [mode]의 소리와 진동을 확인할 수 있게 알림을 잠깐 띄운다.
  Future<void> preview(NotificationMode mode);

  /// 알림 패키지가 저장해 둔 예약 목록. 앱을 강제 종료하면 기기의 알람은
  /// 사라지지만 이 목록에는 남는다.
  Future<Set<int>> pendingCheerIds();

  /// [cheerIds] 중 기기에 알람이 실제로 등록되어 있는 것. 앱 이름이 바뀌기 전의
  /// 제목이나 [mode]와 다른 방식으로 등록된 것은 다시 등록하도록 뺀다.
  Future<Set<int>> registeredCheerIds(
    List<int> cheerIds,
    NotificationMode mode,
  );

  Future<void> cancel(int cheerId);

  /// 아직 울리지 않은 예약을 모두 취소한다.
  Future<void> cancelAllPending();
}

class LocalNotificationGateway implements NotificationGateway {
  static const _alarms = MethodChannel('cheerful/alarms');
  static const _title = '응원할게';

  final _plugin = FlutterLocalNotificationsPlugin();

  /// 예약에 적어 두는 값. 소리 모드는 모드를 저장하기 전에 등록한 알림과 같다.
  static String _payload(int cheerId, NotificationMode mode) =>
      mode == NotificationMode.sound ? '$cheerId' : '$cheerId:${mode.name}';

  static int? _cheerId(String? payload) =>
      int.tryParse(payload?.split(':').first ?? '');

  @override
  Future<void> initialize({required void Function(int cheerId) onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = _cheerId(response.payload);
        if (id != null) onTap(id);
      },
    );
  }

  @override
  Future<int?> launchCheerId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return _cheerId(details.notificationResponse?.payload);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> areNotificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<void> openSystemSettings() async =>
      _android?.openAppNotificationSettings();

  @override
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
    required NotificationMode mode,
  }) => _plugin.zonedSchedule(
    id: cheerId,
    title: _title,
    body: text,
    payload: _payload(cheerId, mode),
    // 반복 없이 한 번만 울리므로 같은 순간을 UTC로 나타내면 충분하다.
    scheduledDate: tz.TZDateTime.from(at, tz.UTC),
    // 정확한 알람 권한을 쓰지 않으므로 늦게 울릴 수 있다.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: _details(mode, text),
  );

  static NotificationDetails _details(
    NotificationMode mode,
    String text, {
    int? timeoutAfter,
  }) => NotificationDetails(
    // Android 8.0부터 채널의 소리와 진동은 바꿀 수 없어 모드마다 채널을 둔다.
    android: AndroidNotificationDetails(
      switch (mode) {
        NotificationMode.sound => 'cheers',
        NotificationMode.vibrate => 'cheers_vibrate',
        NotificationMode.silent => 'cheers_silent',
      },
      switch (mode) {
        NotificationMode.sound => '응원 알림',
        NotificationMode.vibrate => '응원 알림 (진동)',
        NotificationMode.silent => '응원 알림 (무음)',
      },
      playSound: mode == NotificationMode.sound,
      enableVibration: mode != NotificationMode.silent,
      channelDescription: '정해둔 시간에 보내는 응원',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(text),
      timeoutAfter: timeoutAfter,
    ),
  );

  @override
  Future<void> preview(NotificationMode mode) {
    const text = '알림이 이렇게 울려요';
    return _plugin.show(
      id: 0, // 응원 ID는 1부터라 겹치지 않는다.
      title: _title,
      body: text,
      notificationDetails: _details(mode, text, timeoutAfter: 3000),
    );
  }

  @override
  Future<Set<int>> pendingCheerIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<Set<int>> registeredCheerIds(
    List<int> cheerIds,
    NotificationMode mode,
  ) async {
    final current = {
      for (final request in await _plugin.pendingNotificationRequests())
        if (request.title == _title &&
            request.payload == _payload(request.id, mode))
          request.id,
    };
    return {
      ...?await _alarms.invokeListMethod<int>('registered', [
        for (final id in cheerIds)
          if (current.contains(id)) id,
      ]),
    };
  }

  @override
  Future<void> cancel(int cheerId) => _plugin.cancel(id: cheerId);

  @override
  Future<void> cancelAllPending() => _plugin.cancelAllPendingNotifications();
}

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => LocalNotificationGateway(),
);
