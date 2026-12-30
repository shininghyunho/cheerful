import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/cheer/cheer_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_shell.dart';

/// 화면 경로 모음. 경로 문자열은 여기에서만 정의한다.
abstract final class AppRoutes {
  static const home = '/';
  static const history = '/history';
  static const settings = '/settings';
  static String cheer(int id) => '/cheers/$id';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          for (final (path, screen) in const [
            (AppRoutes.home, StartScreen()),
            (AppRoutes.history, HistoryScreen()),
            (AppRoutes.settings, SettingsScreen()),
          ])
            GoRoute(
              path: path,
              pageBuilder: (context, state) =>
                  NoTransitionPage(key: state.pageKey, child: screen),
            ),
        ],
      ),
      GoRoute(
        path: '/cheers/:id',
        builder: (context, state) =>
            CheerScreen(cheerId: int.parse(state.pathParameters['id']!)),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
