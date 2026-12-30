import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../update/update_view.dart';
import 'settings_store.dart';
import 'widgets/notification_off_banner.dart';
import 'widgets/notification_tiles.dart';
import 'widgets/style_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SceneScaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        children: [
          const NotificationOffBanner(),
          const _SectionTitle('응원 스타일'),
          _Section(
            child: StylePicker(
              selected: ref.watch(cheerStyleProvider).value,
              onChanged: ref.read(settingsStoreProvider).setStyle,
            ),
          ),
          const _SectionTitle('알림'),
          const _Section(child: NotificationTiles()),
          const _SectionTitle('앱 정보'),
          const _Section(child: UpdateTile()),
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
