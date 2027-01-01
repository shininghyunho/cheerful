import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../notifications/notification_gateway.dart';
import '../settings_store.dart';

/// 알림이 실제로 오지 않을 때만 보이는 안내.
///
/// 기기에서 앱 알림이 꺼져 있거나, 켜진 알림이 하나도 없을 때 보여준다.
/// [onTurnOn]은 켜진 알림이 없을 때 알림을 켜는 화면으로 가는 길이다.
/// 이미 그 화면이면 넘기지 않는다.
class NotificationOffBanner extends ConsumerWidget {
  const NotificationOffBanner({super.key, this.onTurnOn});

  final VoidCallback? onTurnOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final systemOff =
        !(ref.watch(notificationsEnabledProvider).value ?? true);
    final alarms = ref.watch(notificationSettingsProvider).value;
    final noneEnabled = alarms != null && !alarms.any((a) => a.enabled);
    if (!systemOff && !noneEnabled) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        title: Text(systemOff ? '알림이 꺼져 있어요' : '켜진 알림이 없어요'),
        subtitle: Text(
          systemOff
              ? '알림을 켜야 응원을 받을 수 있어요.'
              : onTurnOn == null
              ? '아래 응원 시계에서 알림을 켜야 응원을 받을 수 있어요.'
              : '설정에서 알림을 켜야 응원을 받을 수 있어요.',
        ),
        trailing: systemOff
            ? TextButton(
                // 권한을 두 번 거절하면 권한 요청 창이 더는 뜨지 않으므로
                // 항상 기기의 알림 설정 화면을 연다.
                onPressed: () =>
                    ref.read(notificationGatewayProvider).openSystemSettings(),
                child: const Text('설정 열기'),
              )
            : onTurnOn == null
            ? null
            : TextButton(onPressed: onTurnOn, child: const Text('알림 켜기')),
      ),
    );
  }
}
