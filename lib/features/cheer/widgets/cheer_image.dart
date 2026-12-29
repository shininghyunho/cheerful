import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/database/enums.dart';

/// 스타일마다 준비된 그림의 수.
const _imagesPerStyle = 3;

/// 응원 스타일에 맞는 그림.
///
/// 응원 ID로 그림을 정하므로 같은 응원을 다시 열면 같은 그림이 나온다.
class CheerImage extends StatelessWidget {
  const CheerImage({super.key, required this.style, required this.cheerId});

  final CheerStyle style;
  final int cheerId;

  @override
  Widget build(BuildContext context) {
    final number = cheerId % _imagesPerStyle + 1;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 360 / 200,
        child: SvgPicture.asset(
          'assets/images/cheer/${style.name}_$number.svg',
        ),
      ),
    );
  }
}
