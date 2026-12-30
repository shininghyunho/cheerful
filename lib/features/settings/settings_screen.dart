import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/router.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/enums.dart';
import '../update/update_view.dart';
import '../../notifications/notification_gateway.dart';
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
          const _SectionTitle('내 문구'),
          const _Section(child: _PhrasesTile()),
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

/// 내 문구 목록을 여는 칸.
class _PhrasesTile extends ConsumerWidget {
  const _PhrasesTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarms = ref.watch(notificationSettingsProvider).value ?? const [];
    final count = alarms.where((a) => a.phrase != null).length;
    return ListTile(
      title: Text(
        '내 문구 $count개',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(AppRoutes.phrases),
    );
  }
}

class _NotificationModePicker extends ConsumerWidget {
  const _NotificationModePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(notificationModeProvider).value;
    return RadioGroup<NotificationMode>(
      groupValue: selected,
      onChanged: (picked) {
        // 이미 고른 것을 다시 누르면 null이 온다. 그때도 다시 들려준다.
        final mode = picked ?? selected;
        if (mode == null) return;
        ref.read(notificationGatewayProvider).preview(mode);
        if (picked != null) {
          ref.read(settingsStoreProvider).setNotificationMode(mode);
        }
      },
      child: Column(
        children: [
          for (final mode in NotificationMode.values)
            RadioListTile(
              value: mode,
              toggleable: true,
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
