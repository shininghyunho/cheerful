import 'package:material_ui/material_ui.dart';

/// 답장으로 고를 수 있는 문구.
const replyOptions = ['맞아 할 수 있어', '그래 해보자', '감동이야'];

/// 누르면 바로 답장이 되는 버튼들. 고른 답장을 다시 누르면 지워진다.
class ReplyButtons extends StatelessWidget {
  const ReplyButtons({super.key, required this.reply, required this.onChanged});

  final String? reply;

  /// 고른 문구를 받는다. 답장을 지울 때는 빈 문자열을 받는다.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final reply = this.reply;
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 버튼이 생기기 전에 직접 입력한 답장.
        if (reply != null && !replyOptions.contains(reply))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('내가 보낸 답장', style: hintStyle),
              Text(reply, style: theme.textTheme.titleMedium),
            ],
          ),
        for (final option in replyOptions)
          _button(theme, option, selected: option == reply),
        if (replyOptions.contains(reply))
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
