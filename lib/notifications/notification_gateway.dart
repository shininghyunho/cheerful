import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

/// 기기의 알림 기능. 테스트에서는 가짜 구현으로 바꾼다.
abstract interface class NotificationGateway {
  /// 앱이 켜져 있을 때 알림을 누르면 [onTap]에 응원 ID를 넘긴다.
  Future<void> initialize({required void Function(int cheerId) onTap});

  /// 종료된 앱이 알림을 눌러 실행되었으면 그 응원 ID, 아니면 null.
  Future<int?> launchCheerId();

  Future<bool> requestPermission();

  /// 같은 [cheerId]로 다시 부르면 기존 예약을 대체한다.
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
  });

  Future<Set<int>> pendingCheerIds();

  Future<void> cancel(int cheerId);
}

class LocalNotificationGateway implements NotificationGateway {
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize({required void Function(int cheerId) onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = int.tryParse(response.payload ?? '');
        if (id != null) onTap(id);
      },
    );
  }

  @override
  Future<int?> launchCheerId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return int.tryParse(details.notificationResponse?.payload ?? '');
  }

  @override
  Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission() ??
      false;

  @override
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
  }) => _plugin.zonedSchedule(
    id: cheerId,
    title: '응원의 한마디',
    body: text,
    payload: '$cheerId',
    // 반복 없이 한 번만 울리므로 같은 순간을 UTC로 나타내면 충분하다.
    scheduledDate: tz.TZDateTime.from(at, tz.UTC),
    // 정확한 알람 권한을 쓰지 않으므로 늦게 울릴 수 있다.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'cheers',
        '응원 알림',
        channelDescription: '정해둔 시간에 보내는 응원',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(text),
      ),
    ),
  );

  @override
  Future<Set<int>> pendingCheerIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<void> cancel(int cheerId) => _plugin.cancel(id: cheerId);
}

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => LocalNotificationGateway(),
);
