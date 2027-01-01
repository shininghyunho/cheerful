import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../cheer/reaction_store.dart';
import '../cheer/widgets/heart_reaction.dart';
import '../cheer/widgets/phrase_text.dart';
import '../cheer/widgets/reply_buttons.dart';
import '../cheer/widgets/xp_toast.dart';
import '../history/history_store.dart';
import '../settings/settings_store.dart';

/// 가장 최근에 받은 응원. 좋아요와 답장을 바로 남길 수 있다.
class LatestCheerCard extends ConsumerWidget {
  const LatestCheerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      // 위쪽은 카드에 앉은 캐릭터의 발과 글자가 겹치지 않게 더 띄운다.
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
      child: switch (ref.watch(latestCheerProvider)) {
        AsyncData(:final value) => _content(context, ref, value),
        AsyncError() => const Text('응원을 불러오지 못했습니다.'),
        _ => const SizedBox(width: double.infinity),
      },
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, HistoryEntry? entry) {
    final theme = Theme.of(context);
    if (entry == null) {
      final alarms = ref.watch(notificationSettingsProvider).value;
      final noneEnabled = alarms != null && !alarms.any((a) => a.enabled);
      return SizedBox(
        width: double.infinity,
        child: Text(
          // 켜진 알림이 없으면 보내겠다고 안내하지 않는다.
          noneEnabled
              ? '켜진 알림이 없어요. 설정에서 알림을 켜주세요.'
              : '정해둔 시간에 응원을 보내드릴게요.',
          style: theme.textTheme.titleMedium,
        ),
      );
    }
    final (:cheer, :phrase, :reaction) = entry;
    final store = ref.read(reactionStoreProvider);
    final at = cheer.scheduledAt;
    final time = TimeOfDay.fromDateTime(at).format(context);
    final date = MaterialLocalizations.of(context).formatShortMonthDay(at);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                DateUtils.isSameDay(at, DateTime.now()) ? time : '$date $time',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            LikeButton(
              // 새 응원으로 바뀌면 이전 응원의 애니메이션을 이어받지 않는다.
              key: ValueKey(cheer.id),
              liked: reaction?.liked ?? false,
              onChanged: (liked) =>
                  showXpToast(context, store.setLiked(cheer.id, liked)),
            ),
          ],
        ),
        PhraseText(
          phrase!.text,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1.42,
          ),
        ),
        const SizedBox(height: 14),
        ReplyButtons(
          cheerId: cheer.id,
          reply: reaction?.reply,
          onChanged: (reply) =>
              showXpToast(context, store.setReply(cheer.id, reply)),
        ),
      ],
    );
  }
}
