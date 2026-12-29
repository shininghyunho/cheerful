import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/database/enums.dart';
import '../../data/phrases/cheer_phrase.dart';
import '../../data/phrases/phrase_picker.dart';
import 'widgets/cheer_image.dart';
import 'widgets/reaction_section.dart';

typedef _ReceivedCheer = ({
  CheerPhrase phrase,
  TimeSlot slot,
  List<CheerPhrase> phrases,
});

/// 받은 응원과 전체 문구. 응원이나 문구가 없으면 null.
final _receivedCheerProvider = FutureProvider.autoDispose
    .family<_ReceivedCheer?, int>((ref, cheerId) async {
      final db = ref.watch(databaseProvider);
      final phrases = await ref.watch(phrasesProvider.future);
      final cheer = await (db.select(
        db.cheers,
      )..where((t) => t.id.equals(cheerId))).getSingleOrNull();
      if (cheer == null) return null;
      final phrase = phrases.where((p) => p.id == cheer.phraseId).firstOrNull;
      if (phrase == null) return null;
      return (phrase: phrase, slot: cheer.slot, phrases: phrases);
    });

/// 받은 응원을 보고 반응을 남기는 화면. 알림을 누르면 열린다.
class CheerScreen extends ConsumerWidget {
  const CheerScreen({super.key, required this.cheerId});

  final int cheerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('도착한 응원')),
      body: switch (ref.watch(_receivedCheerProvider(cheerId))) {
        AsyncData(value: final received?) => _CheerDetail(
          cheerId: cheerId,
          received: received,
        ),
        AsyncData() => const Center(child: Text('응원을 찾을 수 없습니다.')),
        AsyncError() => const Center(child: Text('응원을 불러오지 못했습니다.')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _CheerDetail extends StatefulWidget {
  const _CheerDetail({required this.cheerId, required this.received});

  final int cheerId;
  final _ReceivedCheer received;

  @override
  State<_CheerDetail> createState() => _CheerDetailState();
}

class _CheerDetailState extends State<_CheerDetail> {
  final _random = Random();

  /// 지금 보고 있는 문구. 새로고침으로 바뀌어도 DB에 저장하지 않는다.
  late CheerPhrase _shown = widget.received.phrase;

  void _refresh() {
    final next = pickOtherPhrase(
      phrases: widget.received.phrases,
      style: _shown.style,
      slot: widget.received.slot,
      currentId: _shown.id,
      random: _random,
    );
    if (next == null) return;
    setState(() => _shown = next);
  }

  @override
  Widget build(BuildContext context) {
    final phrase = _shown;
    final author = phrase.author;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            CheerImage(style: phrase.style),
            const SizedBox(height: 32),
            Text(
              phrase.text,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            if (author != null) ...[
              const SizedBox(height: 12),
              Text('- $author', style: textTheme.bodyLarge),
            ],
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('다른 문구 보기'),
            ),
            const SizedBox(height: 16),
            // 어떤 문구를 보고 있어도 반응은 알림으로 받은 응원에 저장한다.
            ReactionSection(cheerId: widget.cheerId),
          ],
        ),
      ),
    );
  }
}
