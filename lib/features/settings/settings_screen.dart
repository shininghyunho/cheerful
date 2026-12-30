import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/enums.dart';
import '../update/update_view.dart';
import 'settings_store.dart';
import 'widgets/cheer_clock.dart';
import 'widgets/notification_off_banner.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SceneScaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        children: [
          const NotificationOffBanner(),
          const _SectionTitle('응원 시계'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: CheerClock(),
          ),
          const _SectionTitle('알림 방식'),
          const _Section(child: _NotificationModePicker()),
          const _SectionTitle('앱 정보'),
          const _Section(child: UpdateTile()),
          const SizedBox(height: 24), // 끝까지 내려도 아래쪽 탭과 붙지 않게 한다.
        ],
      ),
    );
  }
}

class _NotificationModePicker extends ConsumerWidget {
  const _NotificationModePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RadioGroup<NotificationMode>(
      groupValue: ref.watch(notificationModeProvider).value,
      onChanged: (mode) {
        if (mode != null) {
          ref.read(settingsStoreProvider).setNotificationMode(mode);
        }
      },
      child: Column(
        children: [
          for (final mode in NotificationMode.values)
            RadioListTile(
              value: mode,
              title: Text(switch (mode) {
                NotificationMode.sound => '소리',
                NotificationMode.vibrate => '진동',
                NotificationMode.silent => '무음',
              }),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: child,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
