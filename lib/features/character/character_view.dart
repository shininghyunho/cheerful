import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'character_store.dart';

/// 지금 레벨에 맞는 캐릭터 그림.
class CharacterImage extends ConsumerWidget {
  const CharacterImage({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final xp = ref.watch(totalXpProvider).value;
    if (xp == null) return SizedBox.square(dimension: size);
    final level = levelFor(xp);
    return Image.asset(
      'assets/images/character/stage_${stageFor(level)}.png',
      width: size,
      height: size,
      semanticLabel: '레벨 $level 캐릭터',
    );
  }
}

/// 캐릭터의 레벨과 경험치.
class XpStatus extends ConsumerWidget {
  const XpStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(totalXpProvider)) {
      AsyncData(:final value) => _content(context, value),
      AsyncError() => const Text('캐릭터를 불러오지 못했습니다.'),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _content(BuildContext context, int xp) {
    final level = levelFor(xp);
    final progress = xp % xpPerLevel;
    final style = Theme.of(context).textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text('레벨 $level', style: style),
            Text('경험치 $progress / $xpPerLevel', style: style),
          ],
        ),
        LinearProgressIndicator(
          value: progress / xpPerLevel,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          backgroundColor: Theme.of(context).colorScheme.onSurface
              .withValues(alpha: 0.18),
        ),
      ],
    );
  }
}
