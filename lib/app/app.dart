import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/settings_store.dart';
import '../features/update/update_controller.dart';
import '../features/update/update_view.dart';
import '../notifications/cheer_scheduler.dart';
import '../notifications/notification_gateway.dart';
import 'day_part.dart';
import 'router.dart';
import 'theme.dart';

class CheerfulApp extends ConsumerStatefulWidget {
  const CheerfulApp({super.key});

  @override
  ConsumerState<CheerfulApp> createState() => _CheerfulAppState();
}

class _CheerfulAppState extends ConsumerState<CheerfulApp> {
  late final AppLifecycleListener _lifecycle;
  bool _proposingUpdate = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // 기기 설정에서 알림을 켜거나 끄고 돌아왔을 수 있다.
        ref
          ..invalidate(notificationsEnabledProvider)
          // 앱이 멈춰 있던 동안에는 시간대 타이머도 멈춘다.
          ..invalidate(dayPartProvider);
        ref.read(cheerSchedulerProvider).sync();
      },
      // onResume은 알림 창을 내렸다 올려도 불리므로, 다른 앱에 있다가 돌아온 때만 센다.
      onRestart: _proposeUpdate,
    );
    unawaited(_start());
  }

  Future<void> _start() async {
    final gateway = ref.read(notificationGatewayProvider);
    await gateway.initialize(onTap: _openCheer);
    final cheerId = await gateway.launchCheerId();
    if (!mounted) return;
    if (cheerId != null) _openCheer(cheerId);
    unawaited(_proposeUpdate());
    await ref.read(cheerSchedulerProvider).sync();
  }

  /// 새 버전이 있으면 업데이트를 제안한다. 창을 닫으면 미룬 것으로 본다.
  Future<void> _proposeUpdate() async {
    if (_proposingUpdate) return;
    _proposingUpdate = true;
    try {
      final updater = ref.read(updateControllerProvider.notifier);
      final version = await updater.checkOnOpen();
      if (!mounted || version == null) return;
      final context = ref
          .read(routerProvider)
          .routerDelegate
          .navigatorKey
          .currentContext;
      if (context == null || !context.mounted) return;
      await showUpdateDialog(context, version);
      await updater.dismiss(version);
    } finally {
      _proposingUpdate = false;
    }
  }

  void _openCheer(int cheerId) {
    final router = ref.read(routerProvider);
    // uri는 아래 화면 경로라, 실제로 보고 있는 화면은 마지막 match다.
    final current =
        router.routerDelegate.currentConfiguration.matches.last.matchedLocation;
    // 같은 응원 상세를 보고 있으면 그대로 두고, 다른 응원이면 교체한다.
    // 알림을 다시 눌러도 상세 화면이 겹쳐 쌓이지 않는다.
    if (current == AppRoutes.cheer(cheerId)) return;
    if (current.startsWith('/cheers/')) {
      router.pushReplacement(AppRoutes.cheer(cheerId));
    } else {
      router.push(AppRoutes.cheer(cheerId));
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '응원할게',
      theme: themeFor(ref.watch(dayPartProvider)),
      // 스크롤 끝에서 내용이 늘어나는 동안에는 유리 카드가 뒤의 풍경을 읽지 못해
      // 흐림 효과가 사라지므로, 늘어나는 효과를 끈다.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      // 시간 선택 창 같은 기본 화면의 글자를 한국어로 보여준다.
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
