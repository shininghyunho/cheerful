import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'day_part.dart';

/// 시간대별 테마. 저녁은 배경이 어두우므로 글자를 밝게 한다.
ThemeData themeFor(DayPart part) {
  final colors = switch (part) {
    DayPart.morning => ColorScheme.fromSeed(
      seedColor: const Color(0xFFE8703A),
      primary: const Color(0xFFA63A0A),
      onSurface: const Color(0xFF33180C),
      onSurfaceVariant: const Color(0xFF5E3726),
    ),
    DayPart.noon => ColorScheme.fromSeed(
      seedColor: const Color(0xFF1B7FE0),
      primary: const Color(0xFF0B55B0),
      onSurface: const Color(0xFF0D2440),
      onSurfaceVariant: const Color(0xFF2C4766),
    ),
    DayPart.evening => ColorScheme.fromSeed(
      seedColor: const Color(0xFF51437F),
      brightness: Brightness.dark,
      primary: const Color(0xFFFFE49A),
      onPrimary: const Color(0xFF1A1F45),
      onSurface: const Color(0xFFF3F5FF),
      onSurfaceVariant: const Color(0xFFD5DAFF),
    ),
  };
  return ThemeData(
    colorScheme: colors,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: _overlayStyle(colors.brightness),
    ),
  );
}

/// 휴대폰의 위아래 시스템 영역에도 배경이 보이게 하고, 아이콘은 배경과 반대로
/// 밝거나 어둡게 한다.
SystemUiOverlayStyle _overlayStyle(Brightness background) {
  final dark = background == Brightness.dark;
  return (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(
        systemNavigationBarColor: Colors.transparent,
        // 켜 두면 Android가 버튼 뒤에 반투명한 색을 깐다.
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      );
}
