import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/settings_store.dart';
import '../notifications/cheer_scheduler.dart';
import '../notifications/notification_gateway.dart';
import 'router.dart';

class CheerfulApp extends ConsumerStatefulWidget {
  const CheerfulApp({super.key});

  @override
  ConsumerState<CheerfulApp> createState() => _CheerfulAppState();
}

class _CheerfulAppState extends ConsumerState<CheerfulApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // 기기 설정에서 알림을 켜거나 끄고 돌아왔을 수 있다.
        ref.invalidate(notificationsEnabledProvider);
        ref.read(cheerSchedulerProvider).sync();
      },
    );
    unawaited(_start());
  }

  Future<void> _start() async {
    final gateway = ref.read(notificationGatewayProvider);
    await gateway.initialize(onTap: _openCheer);
    final cheerId = await gateway.launchCheerId();
    if (!mounted) return;
    if (cheerId != null) _openCheer(cheerId);
    await ref.read(cheerSchedulerProvider).sync();
  }

  void _openCheer(int cheerId) =>
      ref.read(routerProvider).push(AppRoutes.cheer(cheerId));

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '응원의 한마디',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
      ),
      // 시간 선택 창 같은 기본 화면의 글자를 한국어로 보여준다.
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
