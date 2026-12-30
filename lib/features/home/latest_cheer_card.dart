import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/router.dart';
import '../cheer/reaction_store.dart';
import '../cheer/widgets/heart_reaction.dart';
import '../cheer/widgets/phrase_text.dart';
import '../history/history_store.dart';

/// 가장 최근에 받은 응원. 좋아요는 바로 누르고, 답장은 상세 화면에서 한다.
class LatestCheerCard extends ConsumerWidget {
  const LatestCheerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      // 위쪽은 카드에 앉은 캐릭터의 발과 글자가 겹치지 않게 더 띄운다.
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
      child: switch (ref.watch(historyProvider)) {
        AsyncData(:final value) => _content(
          context,
          ref,
          // 문구가 없는 응원은 보여줄 내용이 없다.
          value.where((entry) => entry.phrase != null).firstOrNull,
        ),
        AsyncError() => const Text('응원을 불러오지 못했습니다.'),
        _ => const SizedBox(width: double.infinity),
      },
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, HistoryEntry? entry) {
    final theme = Theme.of(context);
    if (entry == null) {
      return SizedBox(
        width: double.infinity,
        child: Text('정해둔 시간에 응원을 보내드릴게요.', style: theme.textTheme.titleMedium),
      );
    }
    final (:cheer, :phrase, :reaction) = entry;
    final at = cheer.scheduledAt;
    final time = TimeOfDay.fromDateTime(at).format(context);
    final date = MaterialLocalizations.of(context).formatShortMonthDay(at);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          DateUtils.isSameDay(at, DateTime.now()) ? time : '$date $time',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        PhraseText(
          phrase!.text,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.42,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () => context.push(AppRoutes.cheer(cheer.id)),
                child: Text(reaction?.reply == null ? '답장하기' : '답장 보기'),
              ),
            ),
            LikeButton(
              // 새 응원으로 바뀌면 이전 응원의 애니메이션을 이어받지 않는다.
              key: ValueKey(cheer.id),
              liked: reaction?.liked ?? false,
              onChanged: (liked) =>
                  ref.read(reactionStoreProvider).setLiked(cheer.id, liked),
            ),
          ],
        ),
      ],
    );
  }
}
