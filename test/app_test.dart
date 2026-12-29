import 'dart:convert';
import 'dart:io';

import 'package:cheerful/app/app.dart';
import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/notifications/notification_gateway.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_notification_gateway.dart';

const firstPhrase = '오늘 할 일 중 가장 작은 것부터 하나 끝내보자.'; // work-001

void main() {
  // 위젯 테스트 안에서는 파일 읽기가 끝나지 않으므로 미리 읽어 둔다.
  final phrases = parsePhrases(
    File('assets/content/cheers_sample.json').readAsStringSync(),
  );
  late AppDatabase db;
  late FakeNotificationGateway gateway;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    gateway = FakeNotificationGateway();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          phrasesProvider.overrideWith((ref) => phrases),
          notificationGatewayProvider.overrideWithValue(gateway),
        ],
        child: const CheerfulApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<int> insertCheer() => db
      .into(db.cheers)
      .insert(
        CheersCompanion.insert(
          phraseId: 'work-001',
          slot: TimeSlot.morning,
          scheduledAt: DateTime(2026, 12, 1, 8),
        ),
      );

  testWidgets('홈에서 기록과 설정 화면으로 이동하고 돌아온다', (tester) async {
    await pumpApp(tester);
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

  testWidgets('앱이 켜져 있을 때 알림을 누르면 해당 응원이 열린다', (tester) async {
    final id = await insertCheer();
    await pumpApp(tester);
    expect(find.text(firstPhrase), findsNothing);

    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.text(firstPhrase), findsOneWidget);
  });

  testWidgets('종료된 앱을 알림으로 열면 해당 응원이 열리고 뒤로 가면 홈이다', (tester) async {
    gateway.launchedBy = await insertCheer();
    await pumpApp(tester);
    expect(find.text(firstPhrase), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('응원의 한마디'), findsOneWidget);
  });

  testWidgets('임시 버튼을 누르면 14일치와 시험용 알림이 예약된다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('10초 뒤 알림 (임시)'));
    await tester.pumpAndSettle();
    expect(find.text('10초 뒤에 알림이 옵니다.'), findsOneWidget);
    expect(gateway.scheduled, hasLength(43));
  });

  testWidgets('샘플 문구 JSON이 앱에 포함되어 있다', (tester) async {
    final raw = await rootBundle.loadString(
      'assets/content/cheers_sample.json',
    );
    expect(jsonDecode(raw) as List, hasLength(80));
  });
}
