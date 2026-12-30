import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/database/app_database.dart';
import '../reaction_store.dart';
import 'heart_reaction.dart';
import 'reply_buttons.dart';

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
        ReplyButtons(
          cheerId: cheerId,
          reply: reaction?.reply,
          onChanged: (reply) => store.setReply(cheerId, reply),
        ),
      ],
    );
  }
}
