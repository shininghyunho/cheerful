import 'package:material_ui/material_ui.dart';

import '../../../data/database/enums.dart';

/// 응원 스타일의 이름, 아이콘, 색.
extension CheerStyleView on CheerStyle {
  String get label => switch (this) {
    CheerStyle.comfort => '응원의 말',
    CheerStyle.advice => '현실적인 조언',
    CheerStyle.wakeup => '각성하는 말',
    CheerStyle.quote => '명언',
    CheerStyle.fortune => '오늘의 운세',
    CheerStyle.idiom => '사자성어',
  };

  IconData get icon => switch (this) {
    CheerStyle.comfort => Icons.favorite_border,
    CheerStyle.advice => Icons.check,
    CheerStyle.wakeup => Icons.bolt,
    CheerStyle.quote => Icons.format_quote,
    CheerStyle.fortune => Icons.auto_awesome,
    CheerStyle.idiom => Icons.menu_book,
  };

  Color get color => switch (this) {
    CheerStyle.comfort => const Color(0xFFB3365B),
    CheerStyle.advice => const Color(0xFF1F5FA8),
    CheerStyle.wakeup => const Color(0xFF8F4700),
    CheerStyle.quote => const Color(0xFF5B3F99),
    CheerStyle.fortune => const Color(0xFF1B6B50),
    CheerStyle.idiom => const Color(0xFF46525C),
  };
}

/// 응원 스타일 중 하나를 고르는 목록.
class StylePicker extends StatelessWidget {
  const StylePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final CheerStyle? selected;
  final ValueChanged<CheerStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<CheerStyle>(
      groupValue: selected,
      onChanged: (style) {
        if (style != null) onChanged(style);
      },
      child: Column(
        children: [
          for (final style in CheerStyle.values)
            RadioListTile(
              value: style,
              title: Text(style.label),
              subtitle: Text(_description(style)),
            ),
        ],
      ),
    );
  }

  static String _description(CheerStyle style) => switch (style) {
    CheerStyle.comfort => '따뜻하고 부담 없는 위로',
    CheerStyle.advice => '냉정하지만 바로 써먹을 수 있는 조언',
    CheerStyle.wakeup => '정신이 번쩍 들게 하는 따끔한 말',
    CheerStyle.quote => '짧고 오래 남는 문장',
    CheerStyle.fortune => '가볍게 즐기는 하루의 운세',
    CheerStyle.idiom => '네 글자에 담긴 옛사람의 지혜',
  };
}
