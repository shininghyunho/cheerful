import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/router.dart';
import '../../app/scene_scaffold.dart';
import '../../notifications/cheer_scheduler.dart';
import '../cheer/widgets/phrase_text.dart';
import 'history_store.dart';

/// 받은 응원과 내 반응을 날짜별로 다시 보는 화면.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    // 앱을 켜 둔 사이에 예약 시각이 지난 응원도 기록에 나오게 한다.
    unawaited(ref.read(cheerSchedulerProvider).sync());
  }

  @override
  Widget build(BuildContext context) {
    return SceneScaffold(
      appBar: AppBar(title: const Text('응원 기록')),
      body: switch (ref.watch(historyProvider)) {
        AsyncData(value: []) => const Center(child: Text('아직 받은 응원이 없어요.')),
        AsyncData(:final value) => _HistoryList(entries: value),
        AsyncError() => const Center(child: Text('응원 기록을 불러오지 못했습니다.')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.entries});

  final List<HistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final date = entry.cheer.scheduledAt;
        // 최신순이므로 바로 위 항목과 날짜가 다르면 새로운 날짜의 시작이다.
        final startsDate =
            index == 0 ||
            !DateUtils.isSameDay(entries[index - 1].cheer.scheduledAt, date);
        if (!startsDate) return _HistoryTile(entry);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_DateHeader(date), _HistoryTile(entry)],
        );
      },
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Semantics(
        header: true,
        child: Text(
          MaterialLocalizations.of(context).formatFullDate(date),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile(this.entry);

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final (:cheer, :phrase, :reaction) = entry;
    final reply = reaction?.reply;
    final time = TimeOfDay.fromDateTime(cheer.scheduledAt).format(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassCard(
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(20, 6, 16, 6),
          title: PhraseText(phrase?.text ?? '지금은 볼 수 없는 문구예요.'),
          subtitle: Text(reply == null ? time : '$time\n내 답장: $reply'),
          trailing: reaction?.liked ?? false
              ? Icon(
                  Icons.favorite,
                  color: Theme.of(context).colorScheme.error,
                  semanticLabel: '좋아요 누름',
                )
              : null,
          // 문구가 없으면 상세 화면에서도 보여줄 내용이 없다.
          onTap: phrase == null
              ? null
              : () => context.push(AppRoutes.cheer(cheer.id)),
        ),
      ),
    );
  }
}
