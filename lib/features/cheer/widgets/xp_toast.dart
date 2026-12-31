import 'package:material_ui/material_ui.dart';

import '../../../data/database/enums.dart';
import '../reaction_store.dart';

/// [save]가 경험치를 바꿨으면 화면 위에서 알림을 내려 보여준다.
Future<void> showXpToast(BuildContext context, Future<XpChange?> save) async {
  // 저장하는 사이에 화면이 바뀔 수 있어 미리 구해 둔다.
  final overlay = Overlay.of(context, rootOverlay: true);
  final change = await save;
  if (change == null || !overlay.mounted) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _XpToast(
      change,
      onDone: () => entry
        ..remove()
        ..dispose(),
    ),
  );
  overlay.insert(entry);
}

/// 내려와서 잠깐 머문 뒤 다시 올라가는 알림.
class _XpToast extends StatefulWidget {
  const _XpToast(this.change, {required this.onDone});

  final XpChange change;
  final VoidCallback onDone;

  @override
  State<_XpToast> createState() => _XpToastState();
}

class _XpToastState extends State<_XpToast>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
    // 기기에서 애니메이션을 꺼도 알림이 떠 있는 시간은 줄이지 않는다.
    animationBehavior: AnimationBehavior.preserve,
  );

  /// 0이면 화면 위에 숨고 1이면 다 내려온다.
  late final _shown = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 12,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 76),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 12,
    ),
  ]).animate(_controller);

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (:kind, :amount) = widget.change;
    final (icon, action) = switch ((kind, amount > 0)) {
      (XpKind.heart, true) => (Icons.favorite, '좋아요를 눌렀어요'),
      (XpKind.heart, false) => (Icons.favorite_border, '좋아요를 취소했어요'),
      (XpKind.reply, true) => (Icons.check, '답장을 보냈어요'),
      (XpKind.reply, false) => (Icons.close, '답장을 지웠어요'),
    };
    final still = MediaQuery.disableAnimationsOf(context);
    final toast = Material(
      color: colors.inverseSurface,
      elevation: 6,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Icon(icon, size: 20, color: const Color(0xFFFF6B81)),
            Flexible(
              child: Text(
                '$action · 경험치 ${amount > 0 ? '+' : ''}$amount',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.onInverseSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Positioned(
      top: 0,
      left: 16,
      right: 16,
      // 알림 아래의 화면은 계속 누를 수 있어야 한다.
      child: IgnorePointer(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: Semantics(
                liveRegion: true,
                child: AnimatedBuilder(
                  animation: _shown,
                  // 다 숨으면 상태 표시줄까지 지나 화면 밖으로 나간다.
                  builder: (context, child) => FractionalTranslation(
                    translation: Offset(0, still ? 0 : (_shown.value - 1) * 3),
                    child: child,
                  ),
                  child: toast,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
