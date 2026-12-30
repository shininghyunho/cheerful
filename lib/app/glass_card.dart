import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// 뒤의 배경이 흐리게 비치는 둥근 카드.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    this.padding = EdgeInsets.zero,
    this.clear = false,
    required this.child,
  });

  final EdgeInsets padding;

  /// 뒤의 내용이 더 잘 비치게 할지 여부.
  final bool clear;
  final Widget child;

  static final _radius = BorderRadius.circular(28);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blur = clear ? 5.0 : 20.0;
    final opacity = switch ((clear, dark)) {
      (true, true) => 0.06,
      (true, false) => 0.14,
      (false, true) => 0.13,
      (false, false) => 0.55,
    };
    return Stack(
      // 좋아요의 하트가 카드 밖까지 떠오르므로 배경만 잘라낸다.
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: _radius,
            child: BackdropFilter.grouped(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: opacity),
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
