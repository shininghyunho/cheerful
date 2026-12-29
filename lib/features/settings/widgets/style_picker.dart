import 'package:material_ui/material_ui.dart';

import '../../../data/database/enums.dart';

/// 응원 스타일 4개 중 하나를 고르는 목록.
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
              title: Text(_label(style)),
              subtitle: Text(_description(style)),
            ),
        ],
      ),
    );
  }

  static String _label(CheerStyle style) => switch (style) {
    CheerStyle.work => '업무 동기부여',
    CheerStyle.family => '가족 생각',
    CheerStyle.comfort => '따뜻한 위로',
    CheerStyle.friend => '장난스러운 친구',
  };

  static String _description(CheerStyle style) => switch (style) {
    CheerStyle.work => '목표를 이루도록 힘을 주는 응원',
    CheerStyle.family => '소중한 사람을 떠올리게 하는 응원',
    CheerStyle.comfort => '지친 마음에 공감하는 응원',
    CheerStyle.friend => '가볍고 유쾌한 응원',
  };
}
