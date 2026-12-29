import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../notifications/notification_gateway.dart';
import '../settings_store.dart';

/// 기기에서 앱 알림이 꺼져 있을 때만 보이는 안내.
class NotificationOffBanner extends ConsumerWidget {
  const NotificationOffBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(notificationsEnabledProvider).value ?? true) {
      return const SizedBox.shrink();
    }
    return Card(
      margin: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        title: const Text('알림이 꺼져 있어요'),
        subtitle: const Text('알림을 켜야 응원을 받을 수 있어요.'),
        // 권한을 두 번 거절하면 권한 요청 창이 더는 뜨지 않으므로
        // 항상 기기의 알림 설정 화면을 연다.
        trailing: TextButton(
          onPressed: () =>
              ref.read(notificationGatewayProvider).openSystemSettings(),
          child: const Text('설정 열기'),
        ),
      ),
    );
  }
}
