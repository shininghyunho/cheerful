import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../notifications/cheer_scheduler.dart';
import '../../notifications/notification_gateway.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      body: Center(
        // 온보딩 화면(#5)이 생기면 지울 임시 버튼.
        child: FilledButton(
          onPressed: () => _startWithDefaults(context, ref),
          child: const Text('10초 뒤 알림 (임시)'),
        ),
      ),
    );
  }

  Future<void> _startWithDefaults(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final scheduler = ref.read(cheerSchedulerProvider);
    final granted = await ref
        .read(notificationGatewayProvider)
        .requestPermission();
    await db
        .into(db.userSettings)
        .insertOnConflictUpdate(
          UserSettingsCompanion.insert(style: CheerStyle.work),
        );
    await scheduler.sync();
    await scheduler.scheduleTest(const Duration(seconds: 10));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(granted ? '10초 뒤에 알림이 옵니다.' : '알림 권한이 꺼져 있습니다.')),
    );
  }
}
