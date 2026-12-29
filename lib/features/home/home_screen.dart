import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../character/character_view.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_store.dart';
import '../settings/widgets/notification_off_banner.dart';

/// 앱의 첫 화면. 스타일을 아직 고르지 않았으면 온보딩을, 골랐으면 홈을 보여준다.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(cheerStyleProvider)) {
      AsyncData(value: null) => const OnboardingScreen(),
      AsyncData() => const HomeScreen(),
      AsyncError() => const Scaffold(
        body: Center(child: Text('설정을 불러오지 못했습니다.')),
      ),
      _ => const Scaffold(),
    };
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('응원의 한마디'),
        actions: [
          IconButton(
            tooltip: '응원 기록',
            icon: const Icon(Icons.history),
            onPressed: () => context.push(AppRoutes.history),
          ),
          IconButton(
            tooltip: '설정',
            icon: const Icon(Icons.settings),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: const Column(
        children: [
          NotificationOffBanner(),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    CharacterView(),
                    SizedBox(height: 32),
                    Text('정해둔 시간에 응원을 보내드릴게요.'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
