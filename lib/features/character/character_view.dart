import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'character_store.dart';

/// 레벨별 임시 외형. 캐릭터 이미지가 준비되면(#10) 교체한다.
const _looks = [
  (icon: Icons.egg, size: 80.0),
  (icon: Icons.cruelty_free, size: 110.0),
  (icon: Icons.emoji_nature, size: 140.0),
];

/// 캐릭터의 외형, 레벨, 경험치를 보여준다.
class CharacterView extends ConsumerWidget {
  const CharacterView({super.key});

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
    final look = _looks[level - 1];
    final isMaxLevel = level == levelThresholds.length;
    final start = levelThresholds[level - 1];
    final next = isMaxLevel ? null : levelThresholds[level];
    return Column(
      children: [
        Icon(
          look.icon,
          size: look.size,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text('레벨 $level', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SizedBox(
          width: 200,
          child: LinearProgressIndicator(
            value: next == null ? 1 : (xp - start) / (next - start),
          ),
        ),
        const SizedBox(height: 8),
        Text(next == null ? '경험치 $xp · 최고 레벨' : '경험치 $xp / $next'),
      ],
    );
  }
}
