import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/settings_store.dart';
import 'glass_card.dart';
import 'router.dart';

/// 홈, 기록, 설정을 오가는 아래쪽 탭. 온보딩이 끝나기 전에는 보이지 않는다.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const _tabs = [AppRoutes.home, AppRoutes.history, AppRoutes.settings];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.watch(cheerStyleProvider).value != null;
    return PopScope(
      // 다른 탭에서 뒤로 가기를 누르면 앱을 닫지 않고 홈으로 간다.
      canPop: location == AppRoutes.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.home);
      },
      child: Scaffold(
        extendBody: true,
        body: child,
        bottomNavigationBar: onboarded
            ? SafeArea(
                minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: GlassCard(
                  child: NavigationBar(
                    height: 64,
                    backgroundColor: Colors.transparent,
                    indicatorColor: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.14),
                    selectedIndex: _tabs.indexOf(location),
                    onDestinationSelected: (index) => context.go(_tabs[index]),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: '홈',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.chat_bubble_outline),
                        selectedIcon: Icon(Icons.chat_bubble),
                        label: '기록',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings),
                        label: '설정',
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
