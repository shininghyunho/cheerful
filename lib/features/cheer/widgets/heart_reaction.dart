import 'dart:math';

import 'package:material_ui/material_ui.dart';

const _heartColor = Color(0xFFFF3040);

/// 좋아요 버튼. 좋아요를 누르면 버튼이 튕기고 작은 하트들이 떠오른다.
class LikeButton extends StatefulWidget {
  const LikeButton({super.key, required this.liked, required this.onChanged});

  final bool liked;
  final ValueChanged<bool> onChanged;

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: 1,
  );

  /// 재생 중인 하트 묶음의 번호. 빠르게 다시 눌러도 앞의 하트가 끊기지 않는다.
  final _bursts = <int>[];
  int _nextBurst = 0;

  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.7), weight: 20),
    TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.3), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 40),
  ]).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    // 기기에서 애니메이션을 끈 사용자에게는 보여주지 않는다.
    if (!widget.liked && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
      setState(() => _bursts.add(_nextBurst++));
    }
    widget.onChanged(!widget.liked);
  }

  @override
  Widget build(BuildContext context) {
    final button = ScaleTransition(
      scale: _scale,
      child: IconButton(
        tooltip: widget.liked ? '좋아요 취소' : '좋아요',
        iconSize: 36,
        isSelected: widget.liked,
        icon: const Icon(Icons.favorite_border),
        selectedIcon: const Icon(Icons.favorite, color: _heartColor),
        onPressed: _toggle,
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        for (final burst in _bursts)
          Positioned.fill(
            key: ValueKey(burst),
            child: FloatingHearts(
              onDone: () => setState(() => _bursts.remove(burst)),
            ),
          ),
      ],
    );
  }
}

/// 크기와 색이 다양한 하트들이 좌우로 흔들리며 위로 올라가다 사라진다.
///
/// 한 번 재생하고 끝나면 [onDone]을 부른다. 자기 영역의 가운데에서 시작해
/// 영역 밖 위쪽까지 그린다.
class FloatingHearts extends StatefulWidget {
  const FloatingHearts({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<FloatingHearts> createState() => _FloatingHeartsState();
}

class _FloatingHeartsState extends State<FloatingHearts>
    with SingleTickerProviderStateMixin {
  static const _count = 12;

  late final List<_Heart> _hearts;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _hearts = [for (var i = 0; i < _count; i++) _Heart.random(i, random)];
    final total = _hearts.map((h) => h.delay + h.life).reduce(max);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total.ceil()),
    )..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 하트가 떠 있는 동안에도 아래 버튼을 누를 수 있어야 한다.
    return IgnorePointer(
      child: CustomPaint(painter: _HeartsPainter(_hearts, _controller)),
    );
  }
}

/// 떠오르는 하트 하나의 움직임. 시간은 밀리초, 길이는 화면 크기 단위다.
class _Heart {
  _Heart.random(int index, Random random)
    : delay = index * _between(random, 70, 110),
      life = _between(random, 1500, 2400),
      rise = _between(random, 210, 320),
      sway = _between(random, 14, 38) * (index.isEven ? -1 : 1),
      swayCount = _between(random, 0.8, 1.4),
      drift = _between(random, -26, 26),
      size = _between(random, 14, 34),
      tilt = _between(random, -0.4, 0.4),
      color = _colors[index % _colors.length];

  static const _colors = [
    _heartColor,
    Color(0xFFFF6B81),
    Color(0xFFFF9F43),
    Color(0xFFFFC93C),
    Color(0xFFC86BFA),
    Color(0xFFFF5FA2),
  ];

  static double _between(Random random, double min, double max) =>
      min + random.nextDouble() * (max - min);

  final double delay;
  final double life;

  /// 위로 올라가는 거리.
  final double rise;

  /// 좌우로 흔들리는 폭과 횟수.
  final double sway;
  final double swayCount;

  /// 사라질 때까지 옆으로 옮겨가는 거리.
  final double drift;
  final double size;

  /// 최대 기울기(라디안).
  final double tilt;
  final Color color;
}

class _HeartsPainter extends CustomPainter {
  _HeartsPainter(this.hearts, this.controller) : super(repaint: controller);

  final List<_Heart> hearts;
  final AnimationController controller;

  /// 가로세로 24 크기의 하트 모양.
  static final _shape = Path()
    ..moveTo(12, 21)
    ..cubicTo(5, 15.5, 2, 12.3, 2, 8.3)
    ..cubicTo(2, 5.3, 4.3, 3, 7.3, 3)
    ..cubicTo(9.2, 3, 10.9, 3.9, 12, 5.4)
    ..cubicTo(13.1, 3.9, 14.8, 3, 16.7, 3)
    ..cubicTo(19.7, 3, 22, 5.3, 22, 8.3)
    ..cubicTo(22, 12.3, 19, 15.5, 12, 21)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final elapsed = controller.value * controller.duration!.inMilliseconds;
    for (final h in hearts) {
      final t = (elapsed - h.delay) / h.life; // 0이면 출발, 1이면 사라짐
      if (t < 0 || t >= 1) continue;
      final x =
          h.drift * t + sin(t * 2 * pi * h.swayCount) * h.sway * min(1, t * 2);
      final y = -h.rise * (1 - pow(1 - t, 1.6));
      final scale = h.size / 24 * min(1, 0.3 + t * 6);
      final opacity = t < 0.6 ? 1.0 : (1 - t) / 0.4;
      canvas
        ..save()
        ..translate(size.width / 2 + x, size.height / 2 + y)
        ..rotate(h.tilt * sin(t * 6))
        ..scale(scale)
        ..translate(-12, -12)
        ..drawPath(_shape, Paint()..color = h.color.withValues(alpha: opacity))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_HeartsPainter old) => old.hearts != hearts;
}
