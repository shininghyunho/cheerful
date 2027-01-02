import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/day_part.dart';
import '../../app/router.dart';
import '../../app/scene_scaffold.dart';
import '../character/character_store.dart';
import '../character/character_view.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_store.dart';
import '../settings/widgets/notification_off_banner.dart';
import 'latest_cheer_card.dart';

/// 앱의 첫 화면. 온보딩을 마치지 않았으면 온보딩을, 마쳤으면 홈을 보여준다.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(onboardedProvider)) {
      AsyncData(value: false) => const OnboardingScreen(),
      AsyncData() => const HomeScreen(),
      AsyncError() => const SceneScaffold(
        body: Center(child: Text('설정을 불러오지 못했습니다.')),
      ),
      _ => const SceneScaffold(body: SizedBox.shrink()),
    };
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final greeting = switch (ref.watch(dayPartProvider)) {
      DayPart.morning => '좋은 아침이에요\n오늘도 힘내요',
      DayPart.noon => '오늘도\n잘하고 있어요',
      DayPart.evening => '오늘 하루도\n고생했어요',
    };
    return SceneScaffold(
      body: SafeArea(
        // 내용이 아래쪽 탭 뒤로 비치도록, 탭 높이만큼의 여백은 스크롤 안에 둔다.
        bottom: false,
        // 화면이 작거나 글자가 크면 스크롤되고, 남는 공간은 캐릭터 위아래에 둔다.
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NotificationOffBanner(
                      onTurnOn: () => context.go(AppRoutes.settings),
                    ),
                    Text(
                      greeting,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800, height: 1.32),
                    ),
                    const SizedBox(height: 16),
                    // 저녁 배경의 달과 글자가 겹치지 않게 왼쪽에만 둔다.
                    const FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.6,
                      child: XpStatus(),
                    ),
                    const SizedBox(height: 8),
                    const Spacer(),
                    const _CharacterOnCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 최근 응원 카드의 윗변에 앉은 캐릭터. 단계가 오를수록 커진다.
class _CharacterOnCard extends ConsumerWidget {
  const _CharacterOnCard();

  /// 캐릭터의 발이 카드와 겹치는 높이.
  static const _overlap = 22.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = levelFor(ref.watch(totalXpProvider).value ?? 0);
    // blank은 그림 위쪽의 투명한 부분이다. 자리를 차지하지 않게 위로 넘긴다.
    final (size, blank) = switch (stageFor(level)) {
      1 => (240.0, 70.0),
      2 => (270.0, 66.0),
      _ => (300.0, 36.0),
    };
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: size - blank - _overlap),
          child: const LatestCheerCard(),
        ),
        // 카드보다 나중에 그려야 발이 카드 앞에 보인다.
        Positioned(
          top: -blank,
          child: IgnorePointer(child: CharacterImage(size: size)),
        ),
      ],
    );
  }
}
