import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/notifications/notification_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('옛 제목으로 등록된 알림은 다시 등록하도록 등록되지 않은 것으로 본다', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async => [
        {'id': 1, 'title': '응원의 한마디', 'body': '문구', 'payload': '1'},
        {'id': 2, 'title': '응원할게', 'body': '문구', 'payload': '2'},
        {'id': 3, 'title': '응원할게', 'body': '문구', 'payload': '3'},
      ],
    );
    // 3은 목록에는 있지만 기기의 알람이 사라진 알림이다.
    messenger.setMockMethodCallHandler(
      const MethodChannel('cheerful/alarms'),
      (call) async => [
        for (final id in call.arguments as List)
          if (id != 3) id,
      ],
    );

    expect(
      await LocalNotificationGateway().registeredCheerIds([
        1,
        2,
        3,
      ], NotificationMode.sound),
      {2},
    );
  });

  test('지금 모드와 다른 모드로 등록된 알림은 다시 등록하도록 뺀다', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async => [
        {'id': 1, 'title': '응원할게', 'body': '문구', 'payload': '1'},
        {'id': 2, 'title': '응원할게', 'body': '문구', 'payload': '2:vibrate'},
        {'id': 3, 'title': '응원할게', 'body': '문구', 'payload': '3:silent'},
      ],
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('cheerful/alarms'),
      (call) async => call.arguments,
    );

    final gateway = LocalNotificationGateway();
    for (final (mode, id) in [
      (NotificationMode.sound, 1),
      (NotificationMode.vibrate, 2),
      (NotificationMode.silent, 3),
    ]) {
      expect(await gateway.registeredCheerIds([1, 2, 3], mode), {id});
    }
  });

  test('미리 듣기는 그 방식의 채널로 잠깐 알림을 띄운다', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final shown = <Map<Object?, Object?>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
            if (call.method == 'show') shown.add(call.arguments as Map);
            return null;
          },
        );

    final gateway = LocalNotificationGateway();
    for (final mode in NotificationMode.values) {
      await gateway.preview(mode);
    }

    final details = [
      for (final call in shown) call['platformSpecifics'] as Map,
    ];
    expect(
      [
        for (final d in details)
          (d['channelId'], d['playSound'], d['enableVibration']),
      ],
      [
        ('cheers', true, true),
        ('cheers_vibrate', false, true),
        ('cheers_silent', false, false),
      ],
    );
    expect([for (final call in shown) call['id']], [0, 0, 0]);
    expect(details.every((d) => d['timeoutAfter'] != null), isTrue);
  });
}
