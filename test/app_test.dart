import 'dart:convert';

import 'package:cheerful/app/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('홈에서 기록과 설정 화면으로 이동하고 돌아온다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CheerfulApp()));
    await tester.pumpAndSettle();
    expect(find.text('응원의 한마디'), findsOneWidget);

    for (final title in ['응원 기록', '설정']) {
      await tester.tap(find.byTooltip(title));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('응원의 한마디'), findsOneWidget);
    }
  });

  testWidgets('샘플 문구 JSON이 앱에 포함되어 있다', (tester) async {
    final raw = await rootBundle.loadString(
      'assets/content/cheers_sample.json',
    );
    expect(jsonDecode(raw) as List, hasLength(80));
  });
}
