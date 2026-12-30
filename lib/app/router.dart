import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/cheer/cheer_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/settings/phrases_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_shell.dart';

/// 화면 경로 모음. 경로 문자열은 여기에서만 정의한다.
abstract final class AppRoutes {
  static const home = '/';
  static const history = '/history';
  static const settings = '/settings';
  static const phrases = '/settings/phrases';
  static String cheer(int id) => '/cheers/$id';
}

GoRoute _tab(String path, Widget screen, {List<RouteBase> routes = const []}) =>
    GoRoute(
      path: path,
      routes: routes,
      pageBuilder: (context, state) =>
          NoTransitionPage(key: state.pageKey, child: screen),
    );

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          _tab(AppRoutes.home, const StartScreen()),
          _tab(AppRoutes.history, const HistoryScreen()),
          _tab(
            AppRoutes.settings,
            const SettingsScreen(),
            routes: [_tab('phrases', const PhrasesScreen())],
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
