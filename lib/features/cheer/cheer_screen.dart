import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/glass_card.dart';
import '../../app/scene_scaffold.dart';
import '../../data/database/app_database.dart';
import '../../data/phrases/cheer_phrase.dart';
import '../character/character_view.dart';
import '../history/history_store.dart';
import 'widgets/phrase_text.dart';
import 'widgets/reaction_section.dart';

/// 받은 응원의 문구. 응원이나 문구가 없으면 null.
final _receivedPhraseProvider = FutureProvider.autoDispose
    .family<CheerPhrase?, int>((ref, cheerId) async {
      final db = ref.watch(databaseProvider);
      final phrases = await ref.watch(phrasesProvider.future);
      final cheer = await (db.select(
        db.cheers,
      )..where((t) => t.id.equals(cheerId))).getSingleOrNull();
      if (cheer == null) return null;
      return phraseOf(cheer, {for (final p in phrases) p.id: p});
    });

/// 받은 응원을 보고 반응을 남기는 화면. 알림을 누르면 열린다.
class CheerScreen extends ConsumerWidget {
  const CheerScreen({super.key, required this.cheerId});

  final int cheerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SceneScaffold(
      appBar: AppBar(title: const Text('도착한 응원')),
      body: switch (ref.watch(_receivedPhraseProvider(cheerId))) {
        AsyncData(value: final phrase?) => _CheerDetail(
          cheerId: cheerId,
          phrase: phrase,
        ),
        AsyncData() => const Center(child: Text('응원을 찾을 수 없습니다.')),
        AsyncError() => const Center(child: Text('응원을 불러오지 못했습니다.')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _CheerDetail extends StatelessWidget {
  const _CheerDetail({required this.cheerId, required this.phrase});

  final int cheerId;
  final CheerPhrase phrase;

  @override
  Widget build(BuildContext context) {
    final author = phrase.author;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const CharacterImage(size: 180),
            const SizedBox(height: 24),
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    PhraseText(
                      phrase.text,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.42,
                      ),
                    ),
                    if (author != null) ...[
                      const SizedBox(height: 12),
                      Text('- $author', style: textTheme.bodyLarge),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: ReactionSection(cheerId: cheerId),
            ),
          ],
        ),
      ),
    );
  }
}
