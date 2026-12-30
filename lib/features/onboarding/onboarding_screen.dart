import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/enums.dart';
import '../../notifications/notification_gateway.dart';
import '../character/character_view.dart';
import '../settings/settings_store.dart';
import '../settings/widgets/cheer_clock.dart';
import '../settings/widgets/style_picker.dart';

/// 처음 실행할 때 보이는 화면. 사용 방법, 스타일, 알림 시간 순서로 진행한다.
///
/// 고른 스타일은 모든 알림에 적용된다. 끝나면 첫 화면이 스스로 홈으로 바뀐다.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _lastStep = 2;

  int _step = 0;
  CheerStyle? _style;
  bool _finishing = false;

  Future<void> _finish() async {
    setState(() => _finishing = true);
    try {
      // 거절해도 진행한다. 알림이 꺼져 있다는 안내는 홈과 설정에 나온다.
      await ref.read(notificationGatewayProvider).requestPermission();
      if (!mounted) return;
      ref.invalidate(notificationsEnabledProvider);
      await ref.read(settingsStoreProvider).finishOnboarding();
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  VoidCallback? _onNext() {
    final style = _style;
    if (_finishing) return null;
    if (_step == 0) return () => setState(() => _step++);
    if (style == null) return null;
    if (_step == _lastStep) return _finish;
    return () async {
      await ref.read(settingsStoreProvider).setAllStyles(style);
      if (mounted) setState(() => _step = _lastStep);
    };
  }

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (_step) {
      0 => ('응원의 한마디', const _Guide()),
      1 => (
        '어떤 응원을 받고 싶나요?',
        StylePicker(
          selected: _style,
          onChanged: (style) => setState(() => _style = style),
        ),
      ),
      _ => ('언제 응원을 보내드릴까요?', const CheerClock()),
    };

    return PopScope(
      // 첫 단계가 아니면 뒤로 가기는 앱을 닫지 않고 이전 단계로 간다.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_finishing) setState(() => _step--);
      },
      child: SceneScaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(_step), // 단계가 바뀌면 맨 위부터 보여준다.
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 32,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 24),
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (_step == 0) ...[
                      const Center(child: CharacterImage(size: 180)),
                      const SizedBox(height: 24),
                    ],
                    // 응원 시계에는 카드가 이미 들어 있다.
                    if (_step == _lastStep)
                      body
                    else
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: body,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_step > 0)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSurface,
                        ),
                        onPressed: _finishing
                            ? null
                            : () => setState(() => _step--),
                        child: const Text('이전'),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton(
                      onPressed: _onNext(),
                      child: Text(_step < _lastStep ? '다음' : '시작하기'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Guide extends StatelessWidget {
  const _Guide();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        ListTile(
          leading: Icon(Icons.notifications_outlined),
          title: Text('정해둔 시간에 응원 알림이 와요'),
          subtitle: Text('알림은 설정한 시간보다 조금 늦게 올 수 있어요.'),
        ),
        ListTile(
          leading: Icon(Icons.touch_app_outlined),
          title: Text('알림을 누르면 응원을 볼 수 있어요'),
        ),
        ListTile(
          leading: Icon(Icons.event_repeat_outlined),
          title: Text('석 달에 한 번은 앱을 열어 주세요'),
          subtitle: Text('앱을 열 때마다 앞으로 90일치 응원이 준비돼요.'),
        ),
      ],
    );
  }
}
