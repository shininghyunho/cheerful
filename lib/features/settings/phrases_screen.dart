import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../notifications/cheer_scheduler.dart';
import '../cheer/widgets/phrase_text.dart';
import 'phrase_sheet.dart';
import 'settings_store.dart';
import 'widgets/cheer_clock.dart';

/// 직접 쓴 문구를 보고, 추가하고, 고치고, 지운다.
class PhrasesScreen extends ConsumerWidget {
  const PhrasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarms = ref.watch(notificationSettingsProvider).value ?? const [];
    final mine = [
      for (final a in alarms)
        if (a.phrase != null) a,
    ];
    final full = alarms.length >= maxAlarms;
    return SceneScaffold(
      appBar: AppBar(title: const Text('내 문구')),
      // 버튼은 아래쪽 탭 바로 위에 두고, 목록의 끝은 버튼에 가리지 않게 띄운다.
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              92 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    if (mine.isEmpty)
                      const ListTile(title: Text('정한 시간에 받고 싶은 말을 써보세요.')),
                    for (final alarm in mine)
                      ListTile(
                        contentPadding: const EdgeInsets.only(
                          left: 20,
                          right: 6,
                        ),
                        title: PhraseText(alarm.phrase!),
                        subtitle: Text(
                          '${TimeOfDay(hour: alarm.minuteOfDay ~/ 60, minute: alarm.minuteOfDay % 60).format(context)}'
                          '${alarm.enabled ? '' : ' · 꺼짐'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '문구 수정',
                              onPressed: () => showPhraseSheet(context, alarm),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: '문구 삭제',
                              // 알림은 하나 이상 있어야 한다.
                              onPressed: alarms.length > 1
                                  ? () => deleteAlarm(
                                      context,
                                      ref.read(settingsStoreProvider),
                                      alarm,
                                    )
                                  : null,
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(148, 52),
                disabledBackgroundColor: Theme.of(context).colorScheme.surface,
              ),
              onPressed: full ? null : () => showPhraseSheet(context),
              child: Text(full ? '알림은 $maxAlarms개까지예요' : '+ 문구 추가'),
            ),
          ),
        ],
      ),
    );
  }
}
