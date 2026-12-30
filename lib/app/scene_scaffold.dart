import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'day_part.dart';

/// 시간대에 맞는 풍경을 배경으로 그리는 [Scaffold].
class SceneScaffold extends ConsumerWidget {
  const SceneScaffold({super.key, this.appBar, required this.body});

  final PreferredSizeWidget? appBar;
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      child: CustomPaint(
        painter: ScenePainter(ref.watch(dayPartProvider)),
        // 유리 카드가 여러 개여도 배경을 한 번만 읽어 흐리게 만든다.
        child: BackdropGroup(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: appBar,
            body: body,
          ),
        ),
      ),
    );
  }
}

/// [part] 시간대의 하늘색. 위에서 아래 순서.
List<Color> skyColors(DayPart part) => switch (part) {
  DayPart.morning => const [
    Color(0xFFFFE0A3),
    Color(0xFFFFC4A8),
    Color(0xFFF7B3B0),
  ],
  DayPart.noon => const [
    Color(0xFF7CC4FB),
    Color(0xFFB5E0FF),
    Color(0xFFE2F5FF),
  ],
  DayPart.evening => const [
    Color(0xFF0C1230),
    Color(0xFF1F2A63),
    Color(0xFF51437F),
  ],
};

/// 하늘, 해나 달, 언덕을 그린다. 좌표는 가로 390, 세로 844 화면이 기준이다.
class ScenePainter extends CustomPainter {
  ScenePainter(this.part);

  final DayPart part;

  @override
  void paint(Canvas canvas, Size size) {
    const base = Size(390, 844);
    final sky = skyColors(part);
    final (farHill, nearHill) = switch (part) {
      DayPart.morning => (const Color(0xFFF8C4AE), const Color(0xFFF2B5A0)),
      DayPart.noon => (const Color(0xFFA5DDB0), const Color(0xFF86CD9B)),
      DayPart.evening => (const Color(0xFF2A2F6E), const Color(0xFF3B3A80)),
    };
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
          stops: const [0, 0.52, 1],
        ).createShader(Offset.zero & size),
    );

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.width / base.width, size.height / base.height);
    switch (part) {
      case DayPart.morning:
        _circle(canvas, 300, 400, 120, const Color(0x40FFF3C4));
        _circle(canvas, 300, 400, 78, const Color(0xFFFFEFB0));
        _cloud(canvas, 250, 150, const Color(0x80FFFFFF));
      case DayPart.noon:
        _circle(canvas, 312, 132, 74, const Color(0x40FFF6C9));
        _circle(canvas, 312, 132, 44, const Color(0xFFFFE680));
        _cloud(canvas, -20, 220, const Color(0xCCFFFFFF));
        _cloud(canvas, 270, 260, const Color(0x99FFFFFF));
      case DayPart.evening:
        for (var i = 0; i < 34; i++) {
          _circle(
            canvas,
            (i * 151) % 390,
            (i * i * 37) % 380 + 12,
            1 + (i % 3) * 0.4,
            Colors.white.withValues(alpha: 0.35 + (i % 4) * 0.15),
          );
        }
        final moon = Path()
          ..addOval(
            Rect.fromCircle(center: const Offset(300, 150), radius: 46),
          );
        final shadow = Path()
          ..addOval(
            Rect.fromCircle(center: const Offset(320, 136), radius: 42),
          );
        canvas.drawPath(
          Path.combine(PathOperation.difference, moon, shadow),
          Paint()..color = const Color(0xFFFFE9A8),
        );
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, 470)
          ..cubicTo(70, 420, 130, 430, 200, 460)
          ..cubicTo(270, 490, 330, 480, 390, 430)
          ..lineTo(390, 844)
          ..lineTo(0, 844)
          ..close(),
        Paint()..color = farHill,
      )
      ..drawPath(
        Path()
          ..moveTo(0, 540)
          ..cubicTo(90, 490, 190, 530, 260, 520)
          ..cubicTo(330, 510, 350, 490, 390, 480)
          ..lineTo(390, 844)
          ..lineTo(0, 844)
          ..close(),
        Paint()..color = nearHill,
      )
      ..restore();
  }

  void _circle(Canvas canvas, double x, double y, double radius, Color color) =>
      canvas.drawCircle(Offset(x, y), radius, Paint()..color = color);

  /// 왼쪽 위가 ([x], [y])인 가로 130, 세로 48 크기의 구름.
  void _cloud(Canvas canvas, double x, double y, Color color) {
    // 하나의 Path로 합쳐야 반투명한 원이 겹친 부분이 진해지지 않는다.
    final path = Path()
      ..addRRect(
        RRect.fromLTRBR(x, y + 22, x + 130, y + 48, const Radius.circular(13)),
      )
      ..addOval(Rect.fromLTWH(x + 22, y + 4, 44, 44))
      ..addOval(Rect.fromLTWH(x + 54, y - 8, 54, 54));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.part != part;
}
