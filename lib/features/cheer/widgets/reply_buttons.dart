import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// 답장으로 고를 수 있는 문구. 다짐, 감동, 고마움으로 나눈다.
///
/// 오래된 휴대폰에서도 보이도록 2018년 이전에 나온 이모지만 쓴다.
const replyPhrases = [
  [
    '맞아 할 수 있어 💪',
    '그래 해보자 🔥',
    '오늘도 가보자고 🚀',
    '한 걸음씩 가볼게 👣',
    '포기 안 할래 ✊',
    '지금 바로 시작 ⚡',
    '나를 믿어볼게 🌟',
    '다시 일어날게 🌱',
  ],
  [
    '감동이야 🥺',
    '마음이 몽글몽글해 🎈',
    '눈물 날 뻔했어 😭',
    '마음에 콕 박혔어 💘',
    '가슴이 두근두근해 💓',
    '오래 기억할게 🌙',
    '이 말이 필요했어 💌',
    '마음이 따뜻해졌어 🧡',
  ],
  [
    '고마워 힘이 나 🍀',
    '덕분에 웃었어 😊',
    '네 말이 최고야 👍',
    '네가 있어 든든해 🐼',
    '사랑해 💖',
    '선물 같은 말이야 🎁',
    '꼭 안아줄게 🤗',
    '완전 공감해 🙌',
  ],
];

/// 응원에 보여줄 답장 3개. 다짐, 감동, 고마움에서 하나씩 무작위로 고른다.
///
/// 화면을 다시 열어도 고른 답장이 버튼에 남아 있도록, 같은 응원이면 항상 같다.
List<String> replyOptionsFor(int cheerId) {
  final random = Random(cheerId);
  return [
    for (final phrases in replyPhrases) phrases[random.nextInt(phrases.length)],
  ]..shuffle(random);
}

/// 누르면 바로 답장이 되는 버튼들. 고른 답장을 다시 누르면 지워진다.
class ReplyButtons extends StatelessWidget {
  const ReplyButtons({
    super.key,
    required this.cheerId,
    required this.reply,
    required this.onChanged,
  });

  final int cheerId;
  final String? reply;

  /// 고른 문구를 받는다. 답장을 지울 때는 빈 문자열을 받는다.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final reply = this.reply;
    final options = replyOptionsFor(cheerId);
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 버튼이 생기기 전에 직접 입력했거나, 버튼에서 빠진 문구로 보낸 답장.
        if (reply != null && !options.contains(reply))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('내가 보낸 답장', style: hintStyle),
              Text(reply, style: theme.textTheme.titleMedium),
            ],
          ),
        for (final option in options)
          _button(theme, option, selected: option == reply),
        if (options.contains(reply))
          Text('고른 답장을 한 번 더 누르면 지워져요.', style: hintStyle),
      ],
    );
  }

  Widget _button(ThemeData theme, String option, {required bool selected}) {
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: FilledButton(
          style: FilledButton.styleFrom(
            // 보이는 높이는 40이고, 누를 수 있는 높이는 위아래 여백을 더해 48이다.
            minimumSize: const Size.fromHeight(40),
            tapTargetSize: MaterialTapTargetSize.padded,
            textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
            backgroundColor: selected
                ? colors.primary
                : Colors.white.withValues(alpha: dark ? 0.14 : 0.75),
            foregroundColor: selected ? colors.onPrimary : colors.onSurface,
            side: BorderSide(
              color: selected
                  ? Colors.transparent
                  : colors.onSurface.withValues(alpha: 0.2),
            ),
          ),
          onPressed: () => onChanged(selected ? '' : option),
          child: Text(option, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
