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
  /// 좋아요를 누른 응원만 보는지 여부. 다른 탭에 갔다 오면 전체로 돌아간다.
  bool _likedOnly = false;

  /// 마지막으로 쓸어 넘긴 방향. 1이면 새 화면이 오른쪽에서, -1이면 왼쪽에서
  /// 들어오고, 버튼으로 바꿨으면 0이라 움직이지 않는다.
  double _slideFrom = 0;

  /// 가로로 쓸기 시작한 위치.
  double _dragStart = 0;

  void _show(bool likedOnly, {double slideFrom = 0}) => setState(() {
    _likedOnly = likedOnly;
    _slideFrom = slideFrom;
  });

  /// 왼쪽으로 쓸면 좋아요, 오른쪽으로 쓸면 전체를 보여준다.
  void _onDragEnd(DragEndDetails details) {
    final dx = details.localPosition.dx - _dragStart;
    if (dx.abs() < 50) return;
    final likedOnly = dx < 0;
    if (likedOnly != _likedOnly) {
      _show(likedOnly, slideFrom: likedOnly ? 1 : -1);
    }
  }

  @override
  void initState() {
    super.initState();
    // 앱을 켜 둔 사이에 예약 시각이 지난 응원도 기록에 나오게 한다.
    unawaited(ref.read(cheerSchedulerProvider).markSent());
  }

  @override
  Widget build(BuildContext context) {
    // 보기를 바꿀 때 로딩 표시가 잠깐 나오며 화면이 깜빡이지 않도록, 반대쪽
    // 보기의 첫 화면을 미리 읽어 둔다.
    ref
      ..listen(historyCountProvider(!_likedOnly), (_, _) {})
      ..listen(
        historyPageProvider((page: 0, likedOnly: !_likedOnly)),
        (_, _) {},
      );
    return SceneScaffold(
      appBar: AppBar(title: const Text('응원 기록')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _FilterBar(likedOnly: _likedOnly, onChanged: _show),
          ),
          Expanded(
            child: GestureDetector(
              // 항목이 없는 빈 곳을 쓸어도 바뀌게 한다.
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (details) =>
                  _dragStart = details.localPosition.dx,
              onHorizontalDragEnd: _onDragEnd,
              child: TweenAnimationBuilder<Offset>(
                // 보기를 바꾸면 새로 만들어 들어오는 움직임을 한 번 재생한다.
                key: ValueKey(_likedOnly),
                tween: Tween(begin: Offset(_slideFrom, 0), end: Offset.zero),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                builder: (context, offset, child) =>
                    FractionalTranslation(translation: offset, child: child),
                child: switch (ref.watch(historyCountProvider(_likedOnly))) {
                  AsyncData(value: 0) when _likedOnly => _NoLikes(
                    onShowAll: () => _show(false),
                  ),
                  AsyncData(value: 0) => const Center(
                    child: Text('아직 받은 응원이 없어요.'),
                  ),
                  AsyncData(:final value) => ListView.builder(
                    itemCount: value,
                    itemBuilder: (context, index) => _HistoryItemView(
                      index: index,
                      count: value,
                      likedOnly: _likedOnly,
                    ),
                  ),
                  AsyncError() => const Center(
                    child: Text('응원 기록을 불러오지 못했습니다.'),
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 전체 기록과 좋아요를 누른 응원 중에서 고르는 막대. 좋아요를 한 번 더 누르면
/// 전체로 돌아간다.
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.likedOnly, required this.onChanged});

  final bool likedOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      clear: true,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _button(
              context,
              selected: !likedOnly,
              onPressed: () => onChanged(false),
              child: const Text('전체'),
            ),
          ),
          Expanded(
            child: _button(
              context,
              selected: likedOnly,
              onPressed: () => onChanged(!likedOnly),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(
                    Icons.favorite,
                    size: 16,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const Text('좋아요'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(
    BuildContext context, {
    required bool selected,
    required VoidCallback onPressed,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: theme.colorScheme.onSurface,
          backgroundColor: selected
              ? Colors.white.withValues(alpha: dark ? 0.18 : 0.5)
              : null,
          minimumSize: const Size.fromHeight(44),
          textStyle: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}

/// 좋아요를 누른 응원이 없을 때의 안내.
class _NoLikes extends StatelessWidget {
  const _NoLikes({required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      // 글자를 크게 설정하거나 화면이 낮아도 잘리지 않게 한다.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Icon(
                Icons.favorite_border,
                size: 40,
                color: theme.colorScheme.error,
              ),
              Text(
                '아직 좋아요를 누른 응원이 없어요',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                '마음에 드는 응원에 좋아요를 누르면\n여기에 모여요',
                textAlign: TextAlign.center,
              ),
              FilledButton(onPressed: onShowAll, child: const Text('전체 기록 보기')),
            ],
          ),
        ),
      ),
    );
  }
}

/// 최신순으로 [index]번째 기록. 자기가 속한 페이지를 구독한다.
class _HistoryItemView extends ConsumerWidget {
  const _HistoryItemView({
    required this.index,
    required this.count,
    required this.likedOnly,
  });

  final int index;
  final int count;
  final bool likedOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = index ~/ historyPageSize;
    // 앞뒤 페이지를 미리 읽는다. 위로 올릴 때 항목이 화면에 들어온 뒤에 읽으면
    // 높이가 바뀌면서 보고 있던 위치가 밀린다.
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor >= 0 && neighbor * historyPageSize < count) {
        ref.listen(
          historyPageProvider((page: neighbor, likedOnly: likedOnly)),
          (_, _) {},
        );
      }
    }

    final provider = historyPageProvider((page: page, likedOnly: likedOnly));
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
