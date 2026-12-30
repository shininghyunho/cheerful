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
    unawaited(ref.read(cheerSchedulerProvider).markSent());
  }

  @override
  Widget build(BuildContext context) {
    return SceneScaffold(
      appBar: AppBar(title: const Text('응원 기록')),
      body: switch (ref.watch(historyCountProvider)) {
        AsyncData(value: 0) => const Center(child: Text('아직 받은 응원이 없어요.')),
        AsyncData(:final value) => ListView.builder(
          itemCount: value,
          itemBuilder: (context, index) =>
              _HistoryItemView(index: index, count: value),
        ),
        AsyncError() => const Center(child: Text('응원 기록을 불러오지 못했습니다.')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// 최신순으로 [index]번째 기록. 자기가 속한 페이지를 구독한다.
class _HistoryItemView extends ConsumerWidget {
  const _HistoryItemView({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = index ~/ historyPageSize;
    // 앞뒤 페이지를 미리 읽는다. 위로 올릴 때 항목이 화면에 들어온 뒤에 읽으면
    // 높이가 바뀌면서 보고 있던 위치가 밀린다.
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor >= 0 && neighbor * historyPageSize < count) {
        ref.listen(historyPageProvider(neighbor), (_, _) {});
      }
    }

    final provider = historyPageProvider(page);
    final items = ref.watch(provider);
    if (items.hasError) {
      return _MessageTile(
        '불러오지 못했습니다. 눌러서 다시 시도하세요.',
        onTap: () => ref.invalidate(provider),
      );
    }
    // 새 응원이 도착하면 전체 개수가 페이지보다 먼저 바뀌어 항목이 아직 없을 수
    // 있다.
    final item = items.value?.elementAtOrNull(index % historyPageSize);
    if (item == null) return const _MessageTile('불러오는 중…');

    final (:entry, :startsDate) = item;
    if (!startsDate) return _HistoryTile(entry);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_DateHeader(entry.cheer.scheduledAt), _HistoryTile(entry)],
    );
  }
}

/// 기록 대신 읽기 상태를 알리는 항목.
class _MessageTile extends StatelessWidget {
  const _MessageTile(this.message, {this.onTap});

  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassCard(
        child: ListTile(title: Text(message), onTap: onTap),
      ),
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
