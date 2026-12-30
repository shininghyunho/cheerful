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
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          children: [
                            _tab(
                              context,
                              AppRoutes.home,
                              '홈',
                              Icons.home_outlined,
                              Icons.home,
                            ),
                            _tab(
                              context,
                              AppRoutes.history,
                              '기록',
                              Icons.chat_bubble_outline,
                              Icons.chat_bubble,
                            ),
                            _tab(
                              context,
                              AppRoutes.settings,
                              '설정',
                              Icons.settings_outlined,
                              Icons.settings,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    String route,
    String label,
    IconData icon,
    IconData selectedIcon,
  ) {
    final selected = location == route;
    final color = Theme.of(context).colorScheme.onSurface;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: color,
            iconColor: color,
            backgroundColor: selected ? color.withValues(alpha: 0.14) : null,
            // 보이는 높이는 40이고, 누를 수 있는 높이는 48이다.
            minimumSize: const Size(84, 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            tapTargetSize: MaterialTapTargetSize.padded,
            visualDensity: VisualDensity.standard,
          ),
          onPressed: () => context.go(route),
          icon: Icon(selected ? selectedIcon : icon, size: 20),
          label: Text(label),
        ),
      ),
    );
  }
}
