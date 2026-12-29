import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/phrases/cheer_phrase.dart';

final _cheerPhraseProvider = FutureProvider.autoDispose
    .family<CheerPhrase?, int>((ref, cheerId) async {
      final db = ref.watch(databaseProvider);
      final cheer = await (db.select(
        db.cheers,
      )..where((t) => t.id.equals(cheerId))).getSingleOrNull();
      final phrases = await ref.watch(phrasesProvider.future);
      return phrases.where((p) => p.id == cheer?.phraseId).firstOrNull;
    });

/// 알림을 누르면 열리는 화면. 지금은 문구만 보여준다. (이미지와 반응은 #6)
class CheerScreen extends ConsumerWidget {
  const CheerScreen({super.key, required this.cheerId});

  final int cheerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('도착한 응원')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: switch (ref.watch(_cheerPhraseProvider(cheerId))) {
            AsyncData(:final value) => Text(
              value?.text ?? '응원을 찾을 수 없습니다.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            AsyncError() => const Text('응원을 불러오지 못했습니다.'),
            _ => const CircularProgressIndicator(),
          },
        ),
      ),
    );
  }
}
