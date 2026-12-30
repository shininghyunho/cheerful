import 'package:cheerful/features/cheer/widgets/reply_buttons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('같은 응원에는 항상 같은 답장 3개가 나온다', () {
    expect(replyOptionsFor(7), replyOptionsFor(7));
  });

  test('다짐, 감동, 고마움에서 하나씩 나온다', () {
    for (var id = 1; id <= 100; id++) {
      final options = replyOptionsFor(id);
      expect(options, hasLength(3));
      for (final phrases in replyPhrases) {
        expect(options.where(phrases.contains), hasLength(1));
      }
    }
  });

  test('응원이 바뀌면 답장도 바뀌고, 준비한 문구가 모두 나온다', () {
    final shown = {for (var id = 1; id <= 300; id++) ...replyOptionsFor(id)};
    expect(shown, replyPhrases.expand((phrases) => phrases).toSet());
  });

  test('모든 답장은 서로 다르고 이모지로 끝난다', () {
    final all = [for (final phrases in replyPhrases) ...phrases];
    expect(all.toSet(), hasLength(all.length));
    for (final phrase in all) {
      final emoji = phrase.split(' ').last;
      expect(emoji.runes.single, greaterThan(0x2600), reason: phrase);
    }
  });
}
