import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/history/history_store.dart';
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
    final onboarded = ref.watch(onboardedProvider).value ?? false;
    // 기록 탭을 열 때 로딩 표시와 기록이 번갈아 나오며 화면이 덜컹거리지 않도록
    // 미리 읽어 둔다. 기록 화면에서는 보이는 페이지만 구독한다.
    if (onboarded && location != AppRoutes.history) {
      ref
        ..listen(historyCountProvider(false), (_, _) {})
        ..listen(historyPageProvider((page: 0, likedOnly: false)), (_, _) {});
    }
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
