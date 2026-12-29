import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/database/app_database.dart';
import '../../../data/database/enums.dart';
import '../settings_store.dart';

/// 아침, 오후, 밤 알림의 시간을 바꾸고 켜거나 끄는 목록. 바꾸면 바로 저장된다.
class NotificationTiles extends ConsumerWidget {
  const NotificationTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(notificationSettingsProvider)) {
      AsyncValue(:final value?) => Column(
        children: [for (final setting in value) _NotificationTile(setting)],
      ),
      AsyncError() => const Text('알림 설정을 불러오지 못했습니다.'),
      _ => const SizedBox.shrink(),
    };
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile(this.setting);

  final NotificationSetting setting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = switch (setting.slot) {
      TimeSlot.morning => '아침',
      TimeSlot.afternoon => '오후',
      TimeSlot.night => '밤',
    };
    final time = TimeOfDay(
      hour: setting.minuteOfDay ~/ 60,
      minute: setting.minuteOfDay % 60,
    );
    final store = ref.read(settingsStoreProvider);

    return ListTile(
      title: Text(label),
      subtitle: Text('${time.format(context)} · 눌러서 시간 변경'),
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: time,
          helpText: '$label 알림 시간',
        );
        if (picked == null || picked == time) return;
        await store.setTime(setting.slot, picked.hour * 60 + picked.minute);
      },
      trailing: Semantics(
        label: '$label 알림',
        child: Switch(
          value: setting.enabled,
          onChanged: (enabled) => store.setEnabled(setting.slot, enabled),
        ),
      ),
    );
  }
}
