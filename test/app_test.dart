import 'dart:convert';
import 'dart:io';

import 'package:cheerful/app/app.dart';
import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/features/cheer/widgets/heart_reaction.dart';
import 'package:cheerful/notifications/notification_gateway.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    db = AppDatabase(
      // 화면이 사라질 때 DB 구독도 바로 끝나야 위젯 테스트가 통과한다.
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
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

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> finishOnboarding() => db
      .into(db.userSettings)
      .insert(UserSettingsCompanion.insert(style: CheerStyle.work));

  Future<int> insertCheer([String phraseId = 'work-001']) => db
      .into(db.cheers)
      .insert(
        CheersCompanion.insert(
          phraseId: phraseId,
          slot: TimeSlot.morning,
          scheduledAt: DateTime(2026, 12, 1, 8),
        ),
      );

  testWidgets('홈에서 기록과 설정 화면으로 이동하고 돌아온다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(find.text('응원의 한마디'), findsOneWidget);

    for (final title in ['응원 기록', '설정']) {
      await tester.tap(find.byTooltip(title));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('응원의 한마디'), findsOneWidget);
    }
  });

  testWidgets('앱이 켜져 있을 때 알림을 누르면 해당 응원이 열린다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    expect(find.text(firstPhrase), findsNothing);

    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.text(firstPhrase), findsOneWidget);
  });

  testWidgets('종료된 앱을 알림으로 열면 해당 응원이 열리고 뒤로 가면 홈이다', (tester) async {
    await finishOnboarding();
    gateway.launchedBy = await insertCheer();
    await pumpApp(tester);
    expect(find.text(firstPhrase), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('응원의 한마디'), findsOneWidget);
  });

  testWidgets('처음 실행하면 온보딩을 거쳐 알림이 예약되고 홈이 열린다', (tester) async {
    gateway.enabled = false;
    await pumpApp(tester);
    expect(find.text('정해둔 시간에 응원 알림이 와요'), findsOneWidget);
    await tapText(tester, '다음');

    // 스타일을 고르기 전에는 넘어갈 수 없다.
    await tapText(tester, '다음');
    expect(find.text('어떤 응원을 받고 싶나요?'), findsOneWidget);
    await tapText(tester, '따뜻한 위로');
    await tapText(tester, '다음');

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(gateway.scheduled, isEmpty);

    await tapText(tester, '시작하기');
    expect(find.text('정해둔 시간에 응원을 보내드릴게요.'), findsOneWidget);
    expect(find.text('알림이 꺼져 있어요'), findsNothing);

    final cheers = await db.select(db.cheers).get();
    expect(cheers, hasLength(180)); // 아침을 껐으므로 2개 × 90일
    expect(cheers.any((c) => c.slot == TimeSlot.morning), isFalse);
    expect(cheers.every((c) => c.phraseId.startsWith('comfort')), isTrue);
    expect(gateway.scheduled, hasLength(180));
  });

  testWidgets('온보딩에서 뒤로 가기를 누르면 이전 단계로 간다', (tester) async {
    await pumpApp(tester);
    await tapText(tester, '다음');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('정해둔 시간에 응원 알림이 와요'), findsOneWidget);
  });

  testWidgets('권한을 거절해도 시작되고, 알림을 켜고 돌아오면 안내가 사라진다', (tester) async {
    gateway
      ..enabled = false
      ..grantOnRequest = false;
    await pumpApp(tester);
    await tapText(tester, '다음');
    await tapText(tester, '업무 동기부여');
    await tapText(tester, '다음');
    await tapText(tester, '시작하기');
    expect(find.text('알림이 꺼져 있어요'), findsOneWidget);

    await tapText(tester, '설정 열기');
    expect(gateway.settingsOpened, 1);

    gateway.enabled = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('알림이 꺼져 있어요'), findsNothing);
  });

  testWidgets('설정에서 바꾼 스타일, 시간, 켜기/끄기가 예약에 반영된다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(gateway.scheduled, hasLength(270));
    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();

    await tapText(tester, '장난스러운 친구');
    var cheers = await db.select(db.cheers).get();
    expect(cheers.every((c) => c.phraseId.startsWith('friend')), isTrue);

    await tester.ensureVisible(find.byType(Switch).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    cheers = await db.select(db.cheers).get();
    expect(cheers.any((c) => c.slot == TimeSlot.night), isFalse);

    // 시간 선택 창을 글자 입력으로 바꿔 오전 8:00을 오전 9:20으로 고친다.
    await tapText(tester, '오전 8:00 · 눌러서 시간 변경');
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9');
    await tester.enterText(find.byType(TextField).last, '20');
    await tapText(tester, '확인');
    expect(find.text('오전 9:20 · 눌러서 시간 변경'), findsOneWidget);

    cheers = await db.select(db.cheers).get();
    final mornings = cheers.where((c) => c.slot == TimeSlot.morning);
    expect(mornings, hasLength(90));
    expect(
      mornings.every(
        (c) => c.scheduledAt.hour == 9 && c.scheduledAt.minute == 20,
      ),
      isTrue,
    );
    expect(gateway.scheduled, {for (final c in cheers) c.id: c.scheduledAt});
  });

  testWidgets('좋아요와 답장이 저장되고 다시 열었을 때 표시된다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    gateway.tap(id);
    await tester.pumpAndSettle();

    // 빈 답장은 저장할 수 없다.
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    // 50자를 넘는 글자는 입력되지 않는다.
    await tester.enterText(find.byType(TextField), '가' * 60);
    await tester.pump();
    expect(find.text('가' * 50), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' 고마워 ');
    await tester.pump();
    await tester.ensureVisible(find.text('저장'));
    await tapText(tester, '저장');
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.byTooltip('좋아요 취소'), findsOneWidget);
    expect(find.text('고마워'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // 답장을 비워 저장하면 지워지고 좋아요는 남는다.
    await tester.ensureVisible(find.byTooltip('답장 수정'));
    await tester.tap(find.byTooltip('답장 수정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.ensureVisible(find.text('저장'));
    await tapText(tester, '저장');
    final reaction = await db.select(db.reactions).getSingle();
    expect((reaction.liked, reaction.reply), (true, null));
  });

  testWidgets('새로고침해도 기록은 그대로이고 답장은 받은 응원에 저장된다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    gateway.tap(id);
    await tester.pumpAndSettle();
    final before = await db.select(db.cheers).get();

    await tester.enterText(find.byType(TextField), '쓰던 답장');
    await tester.ensureVisible(find.text('다른 문구 보기'));
    await tapText(tester, '다른 문구 보기');
    expect(find.text(firstPhrase), findsNothing);
    expect(find.text('쓰던 답장'), findsOneWidget);
    expect(await db.select(db.cheers).get(), before);

    await tester.ensureVisible(find.text('저장'));
    await tapText(tester, '저장');
    final reaction = await db.select(db.reactions).getSingle();
    expect((reaction.cheerId, reaction.reply), (id, '쓰던 답장'));

    // 저장한 답장도 문구를 바꿨을 때 그대로 보인다.
    await tester.ensureVisible(find.text('다른 문구 보기'));
    await tapText(tester, '다른 문구 보기');
    expect(find.text('쓰던 답장'), findsOneWidget);
  });

  testWidgets('좋아요를 누를 때만 하트들이 떠올랐다가 사라진다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    gateway.tap(id);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FloatingHearts), findsOneWidget);

    // 하트가 떠 있는 동안에도 취소할 수 있고, 취소할 때는 새로 나오지 않는다.
    await tester.tap(find.byTooltip('좋아요 취소'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('좋아요'), findsOneWidget);
    expect(find.byType(FloatingHearts), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(FloatingHearts), findsNothing);
  });

  testWidgets('하트가 떠 있을 때 화면을 나가도 오류가 없다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    gateway.tap(id);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('정해둔 시간에 응원을 보내드릴게요.'), findsOneWidget);
  });

  testWidgets('작자가 있는 문구에만 작자를 표시한다', (tester) async {
    await finishOnboarding();
    final withAuthor = await insertCheer('work-006');
    final withoutAuthor = await insertCheer();
    await pumpApp(tester);

    gateway.tap(withAuthor);
    await tester.pumpAndSettle();
    expect(find.text('- 작자 미상'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    gateway.tap(withoutAuthor);
    await tester.pumpAndSettle();
    expect(find.text('- 작자 미상'), findsNothing);
  });

  testWidgets('샘플 문구 JSON이 앱에 포함되어 있다', (tester) async {
    final raw = await rootBundle.loadString(
      'assets/content/cheers_sample.json',
    );
    expect(jsonDecode(raw) as List, hasLength(80));
  });
}
