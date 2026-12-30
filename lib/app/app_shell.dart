import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/settings_store.dart';
import 'bottom_tabs.dart';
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
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: BottomTabs(location: location),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
