import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/database/app_database.dart';
import '../reaction_store.dart';
import 'heart_reaction.dart';

/// 받은 응원에 좋아요와 답장을 남기는 영역.
class ReactionSection extends ConsumerWidget {
  const ReactionSection({super.key, required this.cheerId});

  final int cheerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(reactionProvider(cheerId))) {
      AsyncData(:final value) => _content(ref, value),
      AsyncError() => const Text('반응을 불러오지 못했습니다.'),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _content(WidgetRef ref, Reaction? reaction) {
    final store = ref.read(reactionStoreProvider);
    return Column(
      children: [
        LikeButton(
          liked: reaction?.liked ?? false,
          onChanged: (liked) => store.setLiked(cheerId, liked),
        ),
        const SizedBox(height: 16),
        _Reply(
          reply: reaction?.reply,
          onSave: (text) => store.setReply(cheerId, text),
        ),
      ],
    );
  }
}

/// 저장한 답장을 보여준다. 답장이 없거나 수정 중이면 입력창을 보여준다.
class _Reply extends StatefulWidget {
  const _Reply({required this.reply, required this.onSave});

  final String? reply;
  final Future<void> Function(String text) onSave;

  @override
  State<_Reply> createState() => _ReplyState();
}

class _ReplyState extends State<_Reply> {
  final _controller = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _edit() {
    _controller.text = widget.reply ?? '';
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    await widget.onSave(_controller.text);
    if (!mounted) return;
    _controller.clear();
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final reply = widget.reply;
    if (reply != null && !_editing) {
      return Card(
        child: ListTile(
          title: Text(reply),
          subtitle: const Text('내가 보낸 답장'),
          trailing: IconButton(
            tooltip: '답장 수정',
            icon: const Icon(Icons.edit),
            onPressed: _edit,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextField(
          controller: _controller,
          maxLength: maxReplyLength,
          minLines: 1,
          maxLines: 3,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: '답장하기',
            border: OutlineInputBorder(),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_editing)
              TextButton(
                onPressed: () => setState(() => _editing = false),
                child: const Text('취소'),
              ),
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, _) => FilledButton(
                // 수정 중에는 내용을 비워 저장하면 답장이 지워진다.
                onPressed: _editing || value.text.trim().isNotEmpty
                    ? _save
                    : null,
                child: const Text('저장'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
