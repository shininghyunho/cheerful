import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../slow_keyboard.dart';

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

/// 직접 쓰는 답장의 최대 글자 수.
const _maxReplyLength = 50;

/// 누르면 바로 답장이 되는 버튼들과, 답장을 직접 쓰는 입력 칸.
///
/// 고른 답장을 다시 누르면 지워진다. 직접 쓴 답장은 입력 칸 자리에 보여준다.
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
        for (final option in options)
          _button(theme, option, selected: option == reply),
        if (options.contains(reply))
          Text('고른 답장을 한 번 더 누르면 지워져요.', style: hintStyle),
        const SizedBox(height: 4),
        // 새 응원으로 바뀌면, 쓰던 글이 다른 응원의 답장이 되지 않게 비운다.
        _ReplyInput(
          key: ValueKey(cheerId),
          // 직접 썼거나, 버튼에서 빠진 문구로 보낸 답장.
          ownReply: options.contains(reply) ? null : reply,
          onChanged: onChanged,
        ),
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

/// 답장을 직접 쓰는 입력 칸. 직접 쓴 답장이 있으면 그 답장을 대신 보여준다.
class _ReplyInput extends StatefulWidget {
  const _ReplyInput({
    super.key,
    required this.ownReply,
    required this.onChanged,
  });

  final String? ownReply;
  final ValueChanged<String> onChanged;

  @override
  State<_ReplyInput> createState() => _ReplyInputState();
}

class _ReplyInputState extends State<_ReplyInput> {
  final _controller = TextEditingController();

  /// 키보드를 내리는 중일 때만 값이 있다.
  Future<void>? _closing;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() => _closing ??= _lowerKeyboard();

  Future<void> _lowerKeyboard() async {
    final closed = await hideKeyboardSlowly();
    if (!mounted) return;
    // 먼저 포커스를 풀면 시스템이 키보드를 빠르게 닫으므로, 다 내려간 뒤에 푼다.
    if (closed) FocusScope.of(context).unfocus();
    setState(() => _closing = null);
  }

  /// 키보드가 내려가는 도중에 입력 칸을 다시 누르면 계속 쓸 수 있게 한다.
  void _reopen() {
    if (_closing != null && widget.ownReply == null) reopenKeyboard();
  }

  Future<void> _send() async {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText) widget.onChanged(_controller.text);
    await _close();
    if (mounted && hasText) _controller.clear();
  }

  Widget _ownReply(ThemeData theme, String reply) {
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              reply,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: '답장 지우기',
            color: colors.onPrimary,
            onPressed: () => widget.onChanged(''),
            icon: const Icon(Icons.close, size: 20),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ownReply = widget.ownReply;
    // 내려가는 도중에 입력 칸이 사라지면 키보드가 바로 닫히므로, 다 내려간 뒤에 바꾼다.
    if (ownReply != null && _closing == null) return _ownReply(theme, ownReply);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: color, width: width),
    );
    return TextField(
      controller: _controller,
      maxLength: _maxReplyLength,
      minLines: 1,
      maxLines: 3,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      // onSubmitted를 쓰면 _send를 부르기 전에 포커스가 풀려 키보드가 빠르게 닫힌다.
      onEditingComplete: _send,
      onTap: _reopen,
      // Android에서는 바깥을 눌러도 키보드가 저절로 닫히지 않는다.
      onTapOutside: (_) => _close(),
      style: theme.textTheme.bodyMedium,
      // 50자 제한이 보이게 지금 글자 수를 함께 보여준다. 쓰지 않을 때는
      // 자리를 차지하지 않게 숨겨 홈 카드 높이가 늘어나지 않게 한다.
      buildCounter:
          (
            context, {
            required currentLength,
            required isFocused,
            required maxLength,
          }) => currentLength == 0 && !isFocused
          ? const SizedBox.shrink()
          : Text('$currentLength / $maxLength자'),
      decoration: InputDecoration(
        hintText: '하고 싶은 말을 써보세요',
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        isDense: true,
        filled: true,
        fillColor: Colors.white.withValues(alpha: dark ? 0.14 : 0.9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: border(colors.onSurface.withValues(alpha: 0.2), 1),
        focusedBorder: border(colors.primary, 2),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _controller,
          // 보이는 크기는 40이고, 누를 수 있는 크기는 48이다.
          builder: (context, value, _) => Center(
            widthFactor: 1,
            heightFactor: 1,
            child: IconButton.filled(
              tooltip: '답장 보내기',
              style: IconButton.styleFrom(
                fixedSize: const Size.square(40),
                tapTargetSize: MaterialTapTargetSize.padded,
                foregroundColor: colors.onPrimary,
              ),
              onPressed: value.text.trim().isEmpty ? null : _send,
              icon: const Icon(Icons.arrow_upward, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}
