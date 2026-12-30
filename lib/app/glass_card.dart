import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// 뒤의 배경이 흐리게 비치는 둥근 카드.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  static final _radius = BorderRadius.circular(28);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      // 좋아요의 하트가 카드 밖까지 떠오르므로 배경만 잘라낸다.
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: _radius,
            child: BackdropFilter.grouped(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: dark ? 0.13 : 0.55),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: dark ? 0.22 : 0.8),
                  ),
                  borderRadius: _radius,
                ),
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          borderRadius: _radius,
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
