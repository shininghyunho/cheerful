import 'package:material_ui/material_ui.dart';

import '../../../data/database/enums.dart';

/// 응원 스타일에 맞는 그림.
///
/// 이미지 파일이 아직 없어 아이콘으로 대신한다. (이미지 준비는 #10)
class CheerImage extends StatelessWidget {
  const CheerImage({super.key, required this.style});

  final CheerStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Icon(
        switch (style) {
          CheerStyle.work => Icons.rocket_launch,
          CheerStyle.family => Icons.home,
          CheerStyle.comfort => Icons.local_cafe,
          CheerStyle.friend => Icons.celebration,
        },
        size: 88,
        color: colors.onPrimaryContainer,
      ),
    );
  }
}
