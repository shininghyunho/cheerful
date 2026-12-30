import 'package:material_ui/material_ui.dart';

/// 응원 문구. 단어 중간이 아니라 띄어쓰기에서만 줄을 바꾼다.
class PhraseText extends StatelessWidget {
  const PhraseText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// 줄바꿈을 막는, 화면에 보이지 않는 문자(word joiner).
  static const _joiner = '\u2060';

  @override
  Widget build(BuildContext context) {
    return Text(
      text.split(' ').map((word) => word.characters.join(_joiner)).join(' '),
      // 화면을 읽어주는 기능에는 원래 문구를 전달한다.
      semanticsLabel: text,
      style: style,
      textAlign: textAlign,
    );
  }
}
