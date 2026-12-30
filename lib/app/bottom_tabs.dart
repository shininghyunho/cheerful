import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'glass_card.dart';
import 'router.dart';

/// 홈, 기록, 설정을 오가는 탭 막대. 누르거나 옆으로 밀어서 옮긴다.
class BottomTabs extends StatefulWidget {
  const BottomTabs({super.key, required this.location});

  final String location;

  @override
  State<BottomTabs> createState() => _BottomTabsState();
}

class _BottomTabsState extends State<BottomTabs> {
  static const _tabs = [
    (AppRoutes.home, '홈', Icons.home_outlined, Icons.home),
    (AppRoutes.history, '기록', Icons.chat_bubble_outline, Icons.chat_bubble),
    (AppRoutes.settings, '설정', Icons.settings_outlined, Icons.settings),
  ];

  /// 이 거리보다 짧게 밀면 탭을 옮기지 않는다.
  static const _swipeDistance = 50;

  double _dragged = 0;

  /// 탭 아래의 화면(예: 설정의 내 문구)은 그 탭으로 본다.
  int get _index => _tabs.indexWhere(
    (tab) =>
        tab.$1 == widget.location || widget.location.startsWith('${tab.$1}/'),
  );

  void _endSwipe(DragEndDetails _) {
    if (_dragged.abs() < _swipeDistance) return;
    // 왼쪽으로 밀면 다음 탭. Dart의 %는 음수에도 0 이상을 돌려준다.
    final next = (_index + (_dragged < 0 ? 1 : -1)) % _tabs.length;
    context.go(_tabs[next].$1);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      // 밀기로 인식되기 전에 움직인 거리도 포함한다.
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (details) => _dragged += details.delta.dx,
      onHorizontalDragEnd: _endSwipe,
      child: GlassCard(
        clear: true,
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(_index * 2 / (_tabs.length - 1) - 1, 0),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                // 끝에서 살짝 지나쳤다가 붙는다.
                curve: const Cubic(0.45, 0, 0.2, 1.15),
                child: FractionallySizedBox(
                  key: const Key('tab-marker'),
                  widthFactor: 1 / _tabs.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: dark ? 0.18 : 0.5),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [for (final tab in _tabs) Expanded(child: _tab(tab))],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab((String, String, IconData, IconData) tab) {
    final (route, label, icon, selectedIcon) = tab;
    final selected = _tabs[_index].$1 == route;
    final color = Theme.of(context).colorScheme.onSurface;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: color,
            minimumSize: const Size.fromHeight(56),
            padding: EdgeInsets.zero,
            textStyle: Theme.of(context).textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
            visualDensity: VisualDensity.standard,
          ),
          onPressed: () => context.go(route),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Icon(selected ? selectedIcon : icon, size: 22),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
