import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cheerful/app/app.dart';
import 'package:cheerful/app/bottom_tabs.dart';
import 'package:cheerful/app/day_part.dart';
import 'package:cheerful/app/glass_card.dart';
import 'package:cheerful/app/router.dart';
import 'package:cheerful/app/scene_scaffold.dart';
import 'package:cheerful/data/database/app_database.dart';
import 'package:cheerful/data/database/enums.dart';
import 'package:cheerful/data/phrases/cheer_phrase.dart';
import 'package:cheerful/features/cheer/widgets/heart_reaction.dart';
import 'package:cheerful/features/cheer/widgets/phrase_text.dart';
import 'package:cheerful/features/cheer/widgets/reply_buttons.dart';
import 'package:cheerful/features/history/history_store.dart';
import 'package:cheerful/features/home/home_screen.dart';
import 'package:cheerful/features/home/latest_cheer_card.dart';
import 'package:cheerful/features/settings/settings_store.dart';
import 'package:cheerful/features/update/update_controller.dart';
import 'package:cheerful/features/update/update_view.dart';
import 'package:cheerful/notifications/notification_gateway.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_notification_gateway.dart';

const firstPhrase = '월급날 저축을 먼저 떼어놓지 않으면, 남는 돈은 거의 생기지 않는다.'; // advice-001

/// 확인 결과를 정해 두고, 화면이 부른 동작을 기록한다.
class _FakeUpdateController extends UpdateController {
  String? proposal;
  final dismissed = <String>[];
  int opens = 0;
  int runs = 0;

  @override
  Future<String?> checkOnOpen() async {
    opens++;
    return proposal;
  }

  @override
  Future<void> dismiss(String version) async => dismissed.add(version);

  @override
  Future<void> run() async => runs++;
}

void main() {
  // 위젯 테스트 안에서는 파일 읽기가 끝나지 않으므로 미리 읽어 둔다.
  final phrases = parsePhrases(
    File('assets/content/cheers.json').readAsStringSync(),
  );
  late AppDatabase db;
  late FakeNotificationGateway gateway;
  late _FakeUpdateController updater;
  late List<String> keyboardCalls;

  /// 키보드가 다 내려갔는지 알려주는 Android의 응답. 기본은 바로 닫힌다.
  late Future<bool> Function() hideKeyboard;

  setUp(() {
    keyboardCalls = [];
    hideKeyboard = () async => true;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('cheerful/keyboard'), (
          call,
        ) async {
          keyboardCalls.add(call.method);
          return call.method == 'hide' ? await hideKeyboard() : null;
        });
    db = AppDatabase(
      // 화면이 사라질 때 DB 구독도 바로 끝나야 위젯 테스트가 통과한다.
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    gateway = FakeNotificationGateway();
    updater = _FakeUpdateController();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    DayPart part = DayPart.morning,
    List<Override> overrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dayPartProvider.overrideWithValue(part),
          phrasesProvider.overrideWith((ref) => phrases),
          notificationGatewayProvider.overrideWithValue(gateway),
          appVersionProvider.overrideWith((ref) => '1.0.0'),
          updateControllerProvider.overrideWith(() => updater),
          ...overrides,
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

  /// 화면 밖에 있으면 보이는 곳까지 스크롤한 뒤 누른다.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// 응원 시계에서 [label]로 시작하는 알림 버튼.
  Finder alarmButton(String label) => find.byWidgetPredicate(
    (w) => w is Semantics && (w.properties.label?.startsWith(label) ?? false),
  );

  /// 다른 앱으로 갔다가 돌아온다.
  Future<void> leaveAndReturn(WidgetTester tester) async {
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
  }

  /// 화면에 표시된 그림의 파일 경로.
  String shownImage(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    return (image.image as AssetImage).assetName;
  }

  /// 홈이나 상세 화면에 표시된 응원 문구.
  Finder findPhrase(String text) =>
      find.byWidgetPredicate((w) => w is PhraseText && w.text == text);

  Future<void> finishOnboarding() async {
    await db.into(db.userSettings).insert(UserSettingsCompanion.insert());
    await db
        .update(db.notificationSettings)
        .write(
          const NotificationSettingsCompanion(style: Value(CheerStyle.advice)),
        );
  }

  Future<int> insertCheer([String phraseId = 'advice-001']) => db
      .into(db.cheers)
      .insert(
        CheersCompanion.insert(
          phraseId: phraseId,
          scheduledAt: DateTime(2026, 12, 1, 8),
        ),
      );

  testWidgets('탭으로 기록과 설정에 가고, 뒤로 가기를 누르면 홈으로 온다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    for (final (tab, title) in [('기록', '응원 기록'), ('설정', '응원 시계')]) {
      await tapText(tester, tab);
      expect(find.text(title), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    }
  });

  for (final (part, brightness, greeting) in [
    (DayPart.morning, Brightness.light, '좋은 아침이에요'),
    (DayPart.noon, Brightness.light, '잘하고 있어요'),
    (DayPart.evening, Brightness.dark, '고생했어요'),
  ]) {
    testWidgets('${part.name} 시간대에 맞는 배경, 글자 밝기, 인사를 보여준다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester, part: part);
      expect(find.textContaining(greeting), findsOneWidget);

      for (final tab in ['홈', '기록', '설정']) {
        await tapText(tester, tab);
        final scene = find.byType(SceneScaffold);
        final painter = tester
            .widgetList<CustomPaint>(
              find.descendant(of: scene, matching: find.byType(CustomPaint)),
            )
            .map((paint) => paint.painter)
            .whereType<ScenePainter>()
            .single;
        expect(painter.part, part);
        expect(Theme.of(tester.element(scene)).brightness, brightness);
      }
    });
  }

  testWidgets('홈에서 최근 응원에 바로 좋아요와 답장을 남기고, 바꾸고, 지울 수 있다', (tester) async {
    await finishOnboarding();
    await insertCheer('advice-002');
    final id = await db
        .into(db.cheers)
        .insert(
          CheersCompanion.insert(
            phraseId: 'advice-001',
            scheduledAt: DateTime(2026, 12, 1, 15),
          ),
        );
    await pumpApp(tester);
    expect(findPhrase(firstPhrase), findsOneWidget);
    expect(find.byType(PhraseText), findsOneWidget);
    expect(find.text('12월 1일 오후 3:00'), findsOneWidget);

    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('좋아요 취소'), findsOneWidget);
    expect(find.text('경험치 5 / 100'), findsOneWidget);

    Future<(bool, String?)> saved() async {
      final reaction = await db.select(db.reactions).getSingle();
      return (reaction.liked, reaction.reply);
    }

    final [first, second, _] = replyOptionsFor(id);
    await tapVisible(tester, find.text(first));
    expect(await saved(), (true, first));
    await tapVisible(tester, find.text(second));
    expect(await saved(), (true, second));
    expect(find.text('경험치 15 / 100'), findsOneWidget);

    // 고른 답장을 다시 누르면 답장만 지워진다.
    await tapVisible(tester, find.text(second));
    expect(await saved(), (true, null));
    expect(find.text('경험치 5 / 100'), findsOneWidget);
  });

  testWidgets('좋아요와 답장으로 경험치를 받으면 알림이 내려왔다가 사라진다', (tester) async {
    await finishOnboarding();
    final cheerId = await insertCheer();
    await pumpApp(tester);

    // pumpAndSettle은 알림이 사라질 때까지 진행하므로 한 단계씩 넘긴다.
    Future<void> tapAndWait(Finder finder) async {
      await tester.tap(finder);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tapAndWait(find.byTooltip('좋아요'));
    expect(find.text('좋아요를 눌렀어요 · 경험치 +5'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('좋아요를 눌렀어요 · 경험치 +5'), findsNothing);
    expect(find.text('경험치 5 / 100'), findsOneWidget);

    Future<void> expectToast(Finder button, String message, int xp) async {
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tapAndWait(button);
      expect(find.text(message), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
      expect(find.text('경험치 $xp / 100'), findsOneWidget);
    }

    await expectToast(find.byTooltip('좋아요 취소'), '좋아요를 취소했어요 · 경험치 -5', 0);
    await expectToast(find.byTooltip('좋아요'), '좋아요를 눌렀어요 · 경험치 +5', 5);

    final [first, second, _] = replyOptionsFor(cheerId);
    await expectToast(find.text(first), '답장을 보냈어요 · 경험치 +10', 15);

    // 다른 문구로 바꾸면 점수가 그대로라 알림도 없다.
    await tester.ensureVisible(find.text(second));
    await tester.pumpAndSettle();
    await tapAndWait(find.text(second));
    expect(find.textContaining('· 경험치'), findsNothing);
    await tester.pumpAndSettle();

    await expectToast(find.text(second), '답장을 지웠어요 · 경험치 -10', 5);
  });

  testWidgets('직접 입력했던 답장은 그대로 보이고, 버튼으로 바꿀 수 있다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await db
        .into(db.reactions)
        .insert(
          ReactionsCompanion.insert(
            cheerId: Value(id),
            reply: const Value('고마워'),
          ),
        );
    await pumpApp(tester);
    expect(find.text('고마워'), findsOneWidget);
    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.text('고마워'), findsOneWidget);

    final option = replyOptionsFor(id).first;
    await tapVisible(tester, find.text(option));
    expect(find.text('고마워'), findsNothing);
    expect((await db.select(db.reactions).getSingle()).reply, option);
  });

  testWidgets('답장을 직접 써서 보내고, 바꾸고, 지울 수 있다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    final input = find.byType(TextField);
    final send = find.widgetWithIcon(IconButton, Icons.arrow_upward);
    Future<String?> saved() async =>
        (await db.select(db.reactions).getSingle()).reply;

    // 글자 수와 50자 제한이 보인다.
    await tester.ensureVisible(input);
    expect(find.text('0 / 50자'), findsOneWidget);

    // 공백만 있으면 보낼 수 없다.
    await tester.enterText(input, '   ');
    await tester.pump();
    expect(find.text('3 / 50자'), findsOneWidget);
    expect(tester.widget<IconButton>(send).onPressed, isNull);

    await tester.enterText(input, ' 고마워 ');
    await tester.pump();
    await tapVisible(tester, send);
    expect(await saved(), '고마워');
    expect(find.text('고마워'), findsOneWidget);
    expect(input, findsNothing);
    expect(find.text('경험치 10 / 100'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('답장 지우기'));
    expect(await saved(), isNull);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    expect(find.text('경험치 0 / 100'), findsOneWidget);

    // 상세 화면에서도 쓸 수 있고, 50자를 넘는 글자는 입력되지 않는다.
    gateway.tap(id);
    await tester.pumpAndSettle();
    await tester.ensureVisible(input);
    await tester.enterText(input, '가' * 51);
    await tester.pump();
    expect(find.text('50 / 50자'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await saved(), '가' * 50);

    // 버튼을 고르면 직접 쓴 답장을 대신하고, 입력 칸이 다시 나온다.
    final option = replyOptionsFor(id).first;
    await tapVisible(tester, find.text(option));
    expect(await saved(), option);
    expect(input, findsOneWidget);
  });

  testWidgets('답장을 쓰다가 답장 버튼이나 좋아요를 누르면 키보드가 닫힌다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    final option = replyOptionsFor(id).first;

    for (final target in [find.text(option), find.byTooltip('좋아요')]) {
      await tapVisible(tester, find.byType(TextField));
      expect(tester.testTextInput.isVisible, isTrue);
      await tapVisible(tester, target);
      expect(tester.testTextInput.isVisible, isFalse);
    }
    final reaction = await db.select(db.reactions).getSingle();
    expect((reaction.liked, reaction.reply), (true, option));
  });

  testWidgets('키보드가 다 내려간 뒤에 포커스가 풀리고, 답장은 바로 저장된다', (tester) async {
    await finishOnboarding();
    await insertCheer();
    await pumpApp(tester);
    final input = find.byType(TextField);

    for (final (text, send) in [
      ('버튼', () => tester.tap(find.byTooltip('답장 보내기'))),
      ('완료', () => tester.testTextInput.receiveAction(TextInputAction.done)),
    ]) {
      final lowered = Completer<bool>();
      hideKeyboard = () => lowered.future;
      await tapVisible(tester, input);
      await tester.enterText(input, text);
      await tester.pump();
      await send();
      await tester.pumpAndSettle();
      expect((await db.select(db.reactions).getSingle()).reply, text);
      expect(input, findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);

      lowered.complete(true);
      await tester.pumpAndSettle();
      expect(input, findsNothing);
      expect(find.text(text), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);

      await tapVisible(tester, find.byTooltip('답장 지우기'));
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    }
  });

  testWidgets('키보드가 내려가는 도중에 입력 칸을 누르면 계속 쓸 수 있다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    final input = find.byType(TextField);
    final option = replyOptionsFor(id).first;
    final lowered = Completer<bool>();
    hideKeyboard = () => lowered.future;

    await tapVisible(tester, input);
    await tester.enterText(input, '쓰던 글');
    await tapVisible(tester, find.text(option));
    expect((await db.select(db.reactions).getSingle()).reply, option);
    expect(tester.testTextInput.isVisible, isTrue);

    await tapVisible(tester, input);
    expect(keyboardCalls, ['hide', 'reopen']);
    lowered.complete(false);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.text('쓰던 글'), findsOneWidget);

    // 다시 바깥을 누르면 닫힌다.
    hideKeyboard = () async => true;
    await tapVisible(tester, find.byTooltip('좋아요'));
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('키보드가 올라와도 답장 입력 칸이 가려지지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    final input = find.byType(TextField);

    Future<void> expectAboveKeyboard() async {
      await tapVisible(tester, input);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      final rect = tester.getRect(input);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(780 - 320));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
    }

    await expectAboveKeyboard();
    gateway.tap(id);
    await tester.pumpAndSettle();
    await expectAboveKeyboard();
  });

  testWidgets('작은 화면과 큰 글자에서도 답장 버튼이 잘리지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);

    void expectLabelsInsideButtons() {
      for (final option in replyOptionsFor(id)) {
        final button = tester.getRect(
          find.widgetWithText(FilledButton, option),
        );
        final label = tester.getRect(find.text(option));
        expect(button.expandToInclude(label), button);
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(320));
      }
    }

    expectLabelsInsideButtons();
    gateway.tap(id);
    await tester.pumpAndSettle();
    expectLabelsInsideButtons();
  });

  testWidgets('앱이 켜져 있을 때 알림을 누르면 해당 응원이 열린다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    final other = await insertCheer('advice-002');
    await pumpApp(tester);
    expect(find.text('도착한 응원'), findsNothing);

    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.text('도착한 응원'), findsOneWidget);
    expect(findPhrase(firstPhrase), findsOneWidget);

    // 같은 알림을 다시 눌러도 상세 화면이 겹쳐 쌓이지 않는다.
    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.text('도착한 응원'), findsOneWidget);

    // 다른 알림을 누르면 상세 화면이 교체된다.
    gateway.tap(other);
    await tester.pumpAndSettle();
    expect(find.text('도착한 응원'), findsOneWidget);
    expect(findPhrase(firstPhrase), findsNothing);

    // 한 번만 뒤로 가면 홈이다.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('종료된 앱을 알림으로 열면 해당 응원이 열리고 뒤로 가면 홈이다', (tester) async {
    await finishOnboarding();
    gateway.launchedBy = await insertCheer();
    await pumpApp(tester);
    expect(find.text('도착한 응원'), findsOneWidget);
    expect(findPhrase(firstPhrase), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('처음 실행하면 온보딩을 거쳐 알림이 예약되고 홈이 열린다', (tester) async {
    gateway.enabled = false;
    await pumpApp(tester);
    expect(find.text('응원할게'), findsOneWidget);
    expect(find.text('정해둔 시간에 응원 알림이 와요'), findsOneWidget);
    await tapText(tester, '다음');

    // 스타일을 고르기 전에는 넘어갈 수 없다.
    await tapText(tester, '다음');
    expect(find.text('어떤 응원을 받고 싶나요?'), findsOneWidget);
    await tapText(tester, '응원의 말');
    await tapText(tester, '다음');

    await tapVisible(tester, find.byType(Switch));
    expect(gateway.scheduled, isEmpty);

    await tapText(tester, '시작하기');
    expect(find.text('정해둔 시간에 응원을 보내드릴게요.'), findsOneWidget);
    expect(find.text('알림이 꺼져 있어요'), findsNothing);

    final cheers = await db.select(db.cheers).get();
    expect(cheers, hasLength(180)); // 아침을 껐으므로 2개 × 90일
    expect(cheers.any((c) => c.scheduledAt.hour == 8), isFalse);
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
    await tapText(tester, '현실적인 조언');
    await tapText(tester, '다음');
    await tapText(tester, '시작하기');
    expect(find.text('알림이 꺼져 있어요'), findsOneWidget);

    await tapText(tester, '설정 열기');
    expect(gateway.settingsOpened, 1);

    gateway.enabled = true;
    await leaveAndReturn(tester);
    expect(find.text('알림이 꺼져 있어요'), findsNothing);
  });

  testWidgets('켜진 알림이 없으면 홈과 설정에서 알리고 켜는 길을 보여준다', (tester) async {
    await finishOnboarding();
    await db
        .update(db.notificationSettings)
        .write(const NotificationSettingsCompanion(enabled: Value(false)));
    await pumpApp(tester);
    expect(find.text('켜진 알림이 없어요'), findsOneWidget);
    expect(find.text('정해둔 시간에 응원을 보내드릴게요.'), findsNothing);
    expect(
      find.text('켜진 알림이 없어요. 설정에서 알림을 켜주세요.'),
      findsOneWidget,
    );

    await tapText(tester, '알림 켜기');
    expect(find.text('응원 시계'), findsOneWidget);
    expect(find.text('켜진 알림이 없어요'), findsOneWidget);
    expect(find.text('알림 켜기'), findsNothing);

    // 알림을 하나 켜면 안내가 사라진다.
    await tapVisible(tester, find.byType(Switch));
    await tester.pump(syncDelay);
    await tester.pumpAndSettle();
    expect(find.text('켜진 알림이 없어요'), findsNothing);

    await tapText(tester, '홈');
    expect(find.text('정해둔 시간에 응원을 보내드릴게요.'), findsOneWidget);
  });

  /// 고른 알림의 시간.
  String shownTime(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('alarm-time'))).data!;

  /// 설정을 바꾼 뒤 알림을 다시 예약할 때까지 기다린다.
  Future<void> waitForSync(WidgetTester tester) async {
    await tester.pump(syncDelay);
    await tester.pumpAndSettle();
  }

  Future<void> expectScheduled(Map<int, String> styleByMinute) async {
    final cheers = await db.select(db.cheers).get();
    expect(cheers, hasLength(90 * styleByMinute.length));
    expect(
      {
        for (final c in cheers)
          (
            c.scheduledAt.hour * 60 + c.scheduledAt.minute,
            c.phraseId.split('-').first,
          ),
      },
      {
        for (final MapEntry(:key, :value) in styleByMinute.entries)
          (key, value),
      },
    );
    expect(gateway.scheduled, {for (final c in cheers) c.id: c.scheduledAt});
  }

  testWidgets('시계에서 바꾼 스타일, 시간, 켜기/끄기가 예약에 반영된다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    expect(shownTime(tester), '오전 8:00');

    await tapVisible(tester, find.text('오늘의 운세'));
    await waitForSync(tester);
    await expectScheduled({480: 'fortune', 900: 'advice', 1350: 'advice'});

    await tapVisible(tester, find.text('명언'));
    await waitForSync(tester);
    await expectScheduled({480: 'quote', 900: 'advice', 1350: 'advice'});

    await tapVisible(tester, find.byTooltip('30분 뒤로'));
    expect(shownTime(tester), '오전 8:30');
    await tapVisible(tester, find.byTooltip('30분 앞으로'));
    expect(shownTime(tester), '오전 8:00');

    // 시간 선택 창을 글자 입력으로 바꿔 오전 9:20으로 고친다.
    await tapVisible(tester, find.byKey(const Key('alarm-time')));
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9');
    await tester.enterText(find.byType(TextField).last, '20');
    await tapText(tester, '확인');
    expect(shownTime(tester), '오전 9:20');

    await tapVisible(tester, alarmButton('오후 10:30'));
    expect(shownTime(tester), '오후 10:30');
    await tapVisible(tester, find.byType(Switch));
    await waitForSync(tester);
    await expectScheduled({560: 'quote', 900: 'advice'});
  });

  testWidgets('시계의 스타일 버튼은 3칸씩 2줄이고, 사자성어를 고를 수 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await tester.ensureVisible(find.text('사자성어'));
    await tester.pumpAndSettle();

    final centers = [
      for (final label in [
        '응원의 말',
        '현실적인 조언',
        '각성하는 말',
        '명언',
        '오늘의 운세',
        '사자성어',
      ])
        tester.getCenter(find.text(label)),
    ];
    expect({for (final c in centers.take(3)) c.dy}, hasLength(1));
    expect({for (final c in centers.skip(3)) c.dy}, hasLength(1));
    expect(centers[3].dx, centers[0].dx);
    expect(centers[5].dx, centers[2].dx);

    await tapVisible(tester, find.text('사자성어'));
    await waitForSync(tester);
    await expectScheduled({480: 'idiom', 900: 'advice', 1350: 'advice'});
  });

  testWidgets('+ 버튼으로 10개까지 늘리고, 1개까지 줄이고, 되돌릴 수 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    expect(find.text('알림 3개 · 최대 10개'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('알림 추가'));
    expect(shownTime(tester), '오후 7:00'); // 추가한 알림이 바로 선택된다.
    for (var i = 4; i < 10; i++) {
      await tapVisible(tester, find.byTooltip('알림 추가'));
    }
    expect(find.text('알림 10개 · 더 추가할 수 없어요'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('알림 추가'));
    expect(alarmButton('오'), findsNWidgets(10));
    await waitForSync(tester);
    expect(gateway.scheduled, hasLength(450));

    final delete = find.byTooltip('이 알림 삭제');
    for (var left = 9; left >= 1; left--) {
      await tapVisible(tester, delete);
      expect(alarmButton('오'), findsNWidgets(left));
    }
    await tapVisible(tester, delete); // 마지막 하나는 지워지지 않는다.
    expect(alarmButton('오'), findsOneWidget);
    await waitForSync(tester);
    expect(gateway.scheduled, hasLength(90));

    await tapText(tester, '되돌리기');
    expect(alarmButton('오'), findsNWidgets(2));
    await waitForSync(tester);
    expect(gateway.scheduled, hasLength(180));
  });

  /// 알림 버튼을 시계의 [hour]시 방향까지 조금씩 끈다.
  Future<TestGesture> dragToHour(
    WidgetTester tester,
    Finder button,
    double hour,
  ) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    // 0시와 12시 글자의 가운데가 시계의 중심이다.
    final center =
        (tester.getCenter(find.text('0시')) +
            tester.getCenter(find.text('12시'))) /
        2;
    final start = tester.getCenter(button) - center;
    final turn =
        (hour * pi / 12 - pi / 2 - start.direction + pi) % (2 * pi) - pi;
    final gesture = await tester.startGesture(center + start);
    for (var i = 1; i <= 20; i++) {
      await gesture.moveTo(
        center +
            Offset.fromDirection(
              start.direction + turn * i / 20,
              start.distance,
            ),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    return gesture;
  }

  testWidgets('설정에서 고른 알림 방식이 남은 예약에 반영된다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');

    await tester.scrollUntilVisible(
      find.text('무음'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, find.text('무음'));
    await waitForSync(tester);

    expect(
      tester
          .widget<RadioGroup<NotificationMode>>(
            find.byType(RadioGroup<NotificationMode>),
          )
          .groupValue,
      NotificationMode.silent,
    );
    expect(gateway.modes.values.toSet(), {NotificationMode.silent});
  });

  testWidgets('알림 방식을 누를 때마다, 이미 고른 것도, 그 방식을 미리 들려준다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await tester.scrollUntilVisible(
      find.text('무음'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    for (final label in ['소리', '진동', '진동']) {
      await tapVisible(tester, find.text(label));
    }
    await waitForSync(tester);

    expect(gateway.previews, [
      NotificationMode.sound,
      NotificationMode.vibrate,
      NotificationMode.vibrate,
    ]);
    final settings = await db.select(db.userSettings).getSingle();
    expect(settings.notificationMode, NotificationMode.vibrate);
  });

  testWidgets('시계의 아이콘을 끌면 시간이 바뀐다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');

    // 고르지 않은 알림도 바로 끌 수 있고, 다른 알림을 지나갈 수 있다.
    final gesture = await dragToHour(tester, alarmButton('오후 3:00'), 6);
    expect(shownTime(tester), '오전 6:00'); // 손을 떼기 전에도 보인다.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shownTime(tester), '오전 6:00');
    await waitForSync(tester);
    await expectScheduled({360: 'advice', 480: 'advice', 1350: 'advice'});

    // 자정을 넘어 끌 수 있다.
    await (await dragToHour(tester, alarmButton('오후 10:30'), 1)).up();
    await tester.pumpAndSettle();
    expect(shownTime(tester), '오전 1:00');
  });

  testWidgets('다른 알림이 있는 시간까지 끌면 그 직전 시간이 된다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await (await dragToHour(tester, alarmButton('오전 8:00'), 15)).up();
    await tester.pumpAndSettle();
    expect(shownTime(tester), '오후 2:50');
    expect(alarmButton('오'), findsNWidgets(3));
  });

  testWidgets('연달아 바꾸면 화면은 바로 바뀌고 예약은 끝난 뒤 한 번만 바꾼다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    final before = gateway.scheduleCalls;
    for (var i = 0; i < 4; i++) {
      await tapVisible(tester, find.byTooltip('30분 뒤로'));
    }
    expect(shownTime(tester), '오전 10:00');
    expect(gateway.scheduleCalls, before);
    await waitForSync(tester);
    expect(gateway.scheduleCalls, before + 90);
    await expectScheduled({600: 'advice', 900: 'advice', 1350: 'advice'});
  });

  testWidgets('알림을 고르지 않고 시간을 다른 알림 뒤로 옮겨도 같은 알림이 선택되어 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');

    // 가장 이른 오전 8:00 알림이 오후 3:00 알림을 지나간다.
    for (var i = 0; i < 15; i++) {
      await tapVisible(tester, find.byTooltip('30분 뒤로'));
    }
    expect(shownTime(tester), '오후 4:00');
    await waitForSync(tester);
    await expectScheduled({900: 'advice', 960: 'advice', 1350: 'advice'});
  });

  testWidgets('알림을 고르지 않고 다른 알림보다 늦은 시간을 골라도 같은 알림이 선택되어 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await tapVisible(tester, find.byKey(const Key('alarm-time')));
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '4');
    await tapText(tester, '오후');
    await tapText(tester, '확인');
    expect(shownTime(tester), '오후 4:00');
  });

  testWidgets('시계 안내 문구는 배경의 달과 겹쳐도 읽히도록 카드 안에 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester, part: DayPart.evening);
    await tapText(tester, '설정');
    expect(
      find.ancestor(
        of: find.textContaining('아이콘을 끌어'),
        matching: find.byType(GlassCard),
      ),
      findsOneWidget,
    );
  });

  for (final part in DayPart.values) {
    testWidgets('${part.name} 시계에서 고른 알림만 크고 강조색 고리가 있다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester, part: part);
      await tapText(tester, '설정');
      const times = ['오전 8:00', '오후 3:00', '오후 10:30'];

      void expectMarked(String marked) {
        final primary = Theme.of(tester.element(alarmButton(marked)))
            .colorScheme
            .primary;
        for (final time in times) {
          final button = alarmButton(time);
          final ring = tester.widget<Ink>(
            find.descendant(of: button, matching: find.byType(Ink)).first,
          );
          final selected = time == marked;
          expect(
            (ring.decoration! as BoxDecoration).color,
            selected ? primary : Colors.transparent,
            reason: time,
          );
          expect(tester.getSize(button).width, selected ? 54 : 48);
        }
      }

      expectMarked('오전 8:00'); // 고르지 않으면 가장 이른 알림이다.
      await tapVisible(tester, alarmButton('오후 10:30'));
      expectMarked('오후 10:30');
    });
  }

  testWidgets('넓은 화면에서도 시계가 카드 가운데에 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    final card = find.ancestor(
      of: find.text('0시'),
      matching: find.byType(GlassCard),
    );
    expect(
      tester.getCenter(find.text('0시')).dx,
      moreOrLessEquals(tester.getCenter(card).dx, epsilon: 1),
    );
  });

  for (final (part, buttons) in [
    (DayPart.morning, Brightness.dark),
    (DayPart.noon, Brightness.dark),
    (DayPart.evening, Brightness.light),
  ]) {
    testWidgets('${part.name} 배경에서 휴대폰 버튼 영역은 투명하고 버튼이 보인다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester, part: part);
      final style = SystemChrome.latestStyle!;
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
      expect(style.systemNavigationBarIconBrightness, buttons);
      expect(style.statusBarIconBrightness, buttons);
    });
  }

  testWidgets('이미 알림이 있는 시간을 고르면 바꾸지 않고 알려준다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await tapVisible(tester, find.byKey(const Key('alarm-time')));
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '3');
    await tapText(tester, '오후');
    await tapText(tester, '확인');
    expect(find.text('그 시간에는 이미 알림이 있어요'), findsOneWidget);
    expect(shownTime(tester), '오전 8:00');
  });

  testWidgets('작은 화면, 큰 글자, 가까운 시간에도 시계가 넘치거나 겹치지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await finishOnboarding();
    await db.delete(db.notificationSettings).go();
    // 자정 앞뒤로 30분 간격
    for (final minute in [1380, 1410, 0, 30, 60, 90, 120, 150, 180, 210]) {
      await db
          .into(db.notificationSettings)
          .insert(
            NotificationSettingsCompanion.insert(
              minuteOfDay: minute,
              style: CheerStyle.advice,
            ),
          );
    }
    await pumpApp(tester);
    await tapText(tester, '설정');

    // 글자가 크면 시간과 스위치가 두 줄로 나뉜다.
    expect(
      tester.getRect(find.byType(Switch)).top,
      greaterThan(tester.getRect(find.byKey(const Key('alarm-time'))).bottom),
    );
    final buttons = alarmButton('오');
    final rects = [for (var i = 0; i < 10; i++) tester.getRect(buttons.at(i))];
    for (var i = 0; i < 10; i++) {
      for (var j = i + 1; j < 10; j++) {
        expect(
          (rects[i].center - rects[j].center).distance,
          greaterThan(rects[i].width),
        );
      }
    }
    for (final time in ['오후 11:00', '오전 12:00', '오전 1:00']) {
      await tapVisible(tester, alarmButton(time));
      expect(shownTime(tester), time);
    }
  });

  testWidgets('새 버전이 있으면 제안하고, 나중에를 누르면 미룬다', (tester) async {
    await finishOnboarding();
    updater.proposal = '1.1.0';
    await pumpApp(tester);
    expect(find.textContaining('v1.1.0'), findsOneWidget);

    // 창이 떠 있을 때 돌아와도 창이 겹치지 않는다.
    await leaveAndReturn(tester);
    expect(find.text('새 버전이 있어요'), findsOneWidget);

    await tapText(tester, '업데이트');
    expect(updater.runs, 1);
    await tapText(tester, '나중에');
    expect(find.text('새 버전이 있어요'), findsNothing);
    expect(updater.dismissed, ['1.1.0']);
  });

  testWidgets('새 버전이 없으면 창이 없고, 설정에서 직접 확인할 수 있다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(find.text('새 버전이 있어요'), findsNothing);

    await tapText(tester, '설정');
    // 끝까지 내리면 맨 아래 버튼이 탭에 가려지지 않아야 한다.
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('버전 1.0.0'), findsOneWidget);
    await tapText(tester, '업데이트');
    expect(updater.runs, 1);
  });

  testWidgets('다른 앱에 있다가 돌아온 때만 새 버전을 다시 확인한다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(updater.opens, 1);

    // 알림 창을 내렸다 올린 것은 앱을 연 것으로 세지 않는다.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(updater.opens, 1);

    await leaveAndReturn(tester);
    expect(updater.opens, 2);
  });

  testWidgets('좋아요와 답장이 저장되고 다시 열었을 때 표시된다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    final [selected, other, _] = replyOptionsFor(id);
    await pumpApp(tester);
    gateway.tap(id);
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text(selected));
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    gateway.tap(id);
    await tester.pumpAndSettle();
    expect(find.byTooltip('좋아요 취소'), findsOneWidget);
    expect(
      tester.getSemantics(find.text(selected)),
      isSemantics(isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.text(other)),
      isSemantics(isButton: true, isSelected: false),
    );

    // 고른 답장을 다시 누르면 지워지고 좋아요는 남는다.
    await tapVisible(tester, find.text(selected));
    final reaction = await db.select(db.reactions).getSingle();
    expect((reaction.liked, reaction.reply), (true, null));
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
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('작자가 있는 문구에만 작자를 표시한다', (tester) async {
    await finishOnboarding();
    final withAuthor = await insertCheer('quote-007');
    final withPerson = await insertCheer('quote-001');
    final withoutAuthor = await insertCheer();
    await pumpApp(tester);

    gateway.tap(withAuthor);
    await tester.pumpAndSettle();
    expect(find.text('- 작자 미상'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    gateway.tap(withPerson);
    await tester.pumpAndSettle();
    expect(find.text('- 소크라테스'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    gateway.tap(withoutAuthor);
    await tester.pumpAndSettle();
    expect(find.textContaining('- '), findsNothing);
  });

  Future<int> insertHistory(
    String phraseId,
    DateTime at, {
    CheerStatus status = CheerStatus.sent,
  }) => db
      .into(db.cheers)
      .insert(
        CheersCompanion.insert(
          phraseId: phraseId,
          scheduledAt: at,
          status: Value(status),
        ),
      );

  /// 기록 항목에 붙는 좋아요 표시.
  final likeMarks = find.descendant(
    of: find.byType(ListTile),
    matching: find.byIcon(Icons.favorite),
  );

  Future<void> openHistory(WidgetTester tester) async {
    await tapText(tester, '기록');
  }

  String textOf(String phraseId) =>
      phrases.firstWhere((p) => p.id == phraseId).text;

  testWidgets('받은 응원이 없으면 기록 화면에 안내를 보여준다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await openHistory(tester);
    // 발송 전 예약 270개는 기록에 나오지 않는다.
    expect(await db.select(db.cheers).get(), hasLength(270));
    expect(find.text('아직 받은 응원이 없어요.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('기록은 최신순이고 날짜별로 한 번씩만 날짜를 표시한다', (tester) async {
    await finishOnboarding();
    // 저장한 순서가 아니라 예약 시각 순서로 나와야 한다.
    await insertHistory('advice-002', DateTime(2026, 12, 2, 8));
    await insertHistory('advice-001', DateTime(2026, 12, 1, 8));
    await insertHistory('advice-003', DateTime(2026, 12, 2, 15));
    await insertHistory('없는-문구', DateTime(2026, 11, 30, 8));
    await pumpApp(tester);
    await openHistory(tester);

    final titles = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title! as PhraseText).text);
    expect(titles, [
      textOf('advice-003'),
      textOf('advice-002'),
      textOf('advice-001'),
      '지금은 볼 수 없는 문구예요.',
    ]);
    expect(find.text('2026년 12월 2일 수요일'), findsOneWidget);
    expect(find.text('2026년 12월 1일 화요일'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('2026년 12월 1일 화요일')).dy,
      greaterThan(tester.getTopLeft(findPhrase(textOf('advice-002'))).dy),
    );
    expect(find.text('오후 3:00'), findsOneWidget);
  });

  testWidgets('기록을 눌러 상세에서 반응하고 돌아오면 바로 표시된다', (tester) async {
    await finishOnboarding();
    final id = await insertHistory('advice-001', DateTime(2026, 12, 1, 8));
    final option = replyOptionsFor(id).first;
    await pumpApp(tester);
    await openHistory(tester);
    expect(likeMarks, findsNothing);

    await tester.tap(findPhrase(firstPhrase));
    await tester.pumpAndSettle();
    expect(find.text('도착한 응원'), findsOneWidget);
    await tapVisible(tester, find.text(option));
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('응원 기록'), findsOneWidget);
    expect(find.text('오전 8:00\n내 답장: $option'), findsOneWidget);
    expect(likeMarks, findsOneWidget);
  });

  testWidgets('앱을 켜 둔 사이에 시각이 지난 응원도 기록에 나온다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    await insertHistory(
      'advice-001',
      DateTime(2026, 12, 1, 8),
      status: CheerStatus.scheduled,
    );
    await openHistory(tester);
    expect(findPhrase(firstPhrase), findsOneWidget);
  });

  testWidgets('기록을 열 때는 시간이 오래 걸리는 기기 알림 점검을 하지 않는다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(gateway.scheduled, hasLength(270));
    // 점검하면 기기에 없는 알림을 다시 등록한다.
    gateway.scheduled.clear();
    await openHistory(tester);
    expect(gateway.scheduled, isEmpty);
  });

  /// 하루에 3개씩 최신순으로 [count]개를 저장하고, 최신순 ID 목록을 반환한다.
  ///
  /// 문구 길이가 달라 항목마다 높이가 다르다.
  Future<List<int>> insertManyHistory(int count) async {
    final ids = <int>[];
    for (var i = 0; i < count; i++) {
      ids.add(
        await insertHistory(
          phrases[i % phrases.length].id,
          DateTime(2026, 12, 1 - i ~/ 3, 22 - i % 3 * 7),
        ),
      );
    }
    return ids;
  }

  final historyList = find.byType(ListView);

  ScrollPosition historyPosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: historyList, matching: find.byType(Scrollable)),
      )
      .position;

  /// 화면에 만들어진 문구와 세로 위치.
  Map<String, double> phrasePositions(WidgetTester tester) => {
    for (final element
        in find
            .descendant(of: historyList, matching: find.byType(PhraseText))
            .evaluate())
      (element.widget as PhraseText).text: tester
          .getTopLeft(find.byWidget(element.widget))
          .dy,
  };

  /// [delta]만큼 반복해서 움직이며 끝까지 가고, 지나온 문구를 모두 모은다.
  /// 움직인 거리와 항목이 이동한 거리가 다르면 실패한다.
  Future<Set<String>> scrollToEnd(WidgetTester tester, double delta) async {
    final position = historyPosition(tester);
    var shown = phrasePositions(tester);
    final seen = {...shown.keys};
    while (delta > 0
        ? position.pixels < position.maxScrollExtent
        : position.pixels > 0) {
      final before = position.pixels;
      position.jumpTo(
        (before + delta).clamp(0, position.maxScrollExtent).toDouble(),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('불러오는 중…'), findsNothing);
      final moved = position.pixels - before;
      final next = phrasePositions(tester);
      for (final MapEntry(:key, :value) in next.entries) {
        if (shown[key] case final old?) {
          expect(value, moreOrLessEquals(old - moved, epsilon: 0.1));
        }
      }
      shown = next;
      seen.addAll(shown.keys);
    }
    return seen;
  }

  for (final count in [historyPageSize, historyPageSize + 1]) {
    testWidgets('기록이 $count개면 $count개가 모두 나온다', (tester) async {
      await finishOnboarding();
      await insertManyHistory(count);
      await pumpApp(tester);
      await openHistory(tester);
      expect(await scrollToEnd(tester, 200), {
        for (final phrase in phrases.take(count)) phrase.text,
      });
    });
  }

  testWidgets('기록 탭을 누르면 첫 프레임부터 기록이 제자리에 나온다', (tester) async {
    await finishOnboarding();
    await insertManyHistory(historyPageSize * 2);
    await pumpApp(tester);

    for (final from in ['홈', '설정', '홈']) {
      await tapText(tester, from);
      await tester.tap(find.text('기록'));
      final frames = <Map<String, double>>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        frames.add(phrasePositions(tester));
      }
      // 읽기가 끝나기 전에 실패하면 DB를 닫지 못해 테스트가 멈춘다.
      await tester.pumpAndSettle();
      final settled = phrasePositions(tester);
      expect(settled, isNotEmpty);
      expect(frames, everyElement(settled), reason: '$from에서 이동');
    }
  });

  testWidgets('전체와 좋아요를 번갈아 눌러도 첫 프레임부터 기록이 제자리에 나온다', (tester) async {
    await finishOnboarding();
    final ids = await insertManyHistory(3);
    await db
        .into(db.reactions)
        .insert(
          ReactionsCompanion.insert(
            cheerId: Value(ids[1]),
            liked: const Value(true),
          ),
        );
    await pumpApp(tester);
    await openHistory(tester);

    for (final filter in ['좋아요', '전체', '좋아요', '전체']) {
      await tester.tap(find.widgetWithText(TextButton, filter));
      final frames = <Map<String, double>>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        frames.add(phrasePositions(tester));
      }
      // 읽기가 끝나기 전에 실패하면 DB를 닫지 못해 테스트가 멈춘다.
      await tester.pumpAndSettle();
      final settled = phrasePositions(tester);
      expect(settled, isNotEmpty);
      expect(frames, everyElement(settled), reason: '$filter 누름');
    }
  });

  testWidgets('끝까지 내렸다가 올려도 빠지거나 튀지 않고, 멀어진 페이지는 해제된다', (tester) async {
    const count = historyPageSize * 6;
    await finishOnboarding();
    await insertManyHistory(count);
    await pumpApp(tester);
    await openHistory(tester);
    final container = ProviderScope.containerOf(tester.element(historyList));
    List<int> loadedPages() => [
      for (var page = 0; page < 6; page++)
        if (container.read(
          historyPageProvider((page: page, likedOnly: false)).exists,
        ))
          page,
    ];
    final all = {for (final phrase in phrases.take(count)) phrase.text};
    expect(loadedPages(), [0, 1]);

    expect(await scrollToEnd(tester, 200), all);
    await tester.pumpAndSettle();
    expect(loadedPages(), [4, 5]);

    expect(await scrollToEnd(tester, -200), all);
    await tester.pumpAndSettle();
    expect(loadedPages(), [0, 1]);
  });

  test('페이지가 나뉘어도 항목은 한 번씩 나오고 날짜는 바뀔 때만 표시한다', () async {
    // 첫 페이지는 날짜가 바뀌는 곳에서, 둘째 페이지는 같은 날짜 중간에서 끝난다.
    final ids = await insertManyHistory(historyPageSize);
    for (var i = 0; i < historyPageSize + 1; i++) {
      ids.add(await insertHistory('advice-001', DateTime(2026, 1, 2, 8, -i)));
    }
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        phrasesProvider.overrideWith((ref) => phrases),
      ],
    );
    addTearDown(container.dispose);

    final pages = <List<HistoryItem>>[];
    for (var page = 0; page < 3; page++) {
      container.listen(
        historyPageProvider((page: page, likedOnly: false)),
        (_, _) {},
      );
      pages.add(
        await container.read(
          historyPageProvider((page: page, likedOnly: false)).future,
        ),
      );
    }
    expect([for (final page in pages) page.length], [30, 30, 1]);
    expect([
      for (final item in pages.expand((page) => page)) item.entry.cheer.id,
    ], ids);
    expect(
      [for (final item in pages[0]) item.startsDate],
      [for (var i = 0; i < historyPageSize; i++) i % 3 == 0],
    );
    expect(pages[1].first.startsDate, isTrue);
    expect(pages[1].skip(1).any((item) => item.startsDate), isFalse);
    expect(pages[2].single.startsDate, isFalse);
  });

  Future<int> like(int cheerId) => db
      .into(db.reactions)
      .insert(
        ReactionsCompanion.insert(
          cheerId: Value(cheerId),
          liked: const Value(true),
        ),
      );

  Iterable<String> shownPhrases(WidgetTester tester) =>
      tester.widgetList<PhraseText>(find.byType(PhraseText)).map((w) => w.text);

  testWidgets('좋아요를 고르면 좋아요한 응원만 보이고, 다시 누르거나 전체를 누르면 모두 보인다', (tester) async {
    await finishOnboarding();
    await like(await insertHistory('advice-001', DateTime(2026, 12, 1, 8)));
    await insertHistory('advice-002', DateTime(2026, 12, 2, 8));
    await pumpApp(tester);
    await openHistory(tester);
    final all = [textOf('advice-002'), textOf('advice-001')];
    expect(shownPhrases(tester), all);

    await tapText(tester, '좋아요');
    expect(shownPhrases(tester), [textOf('advice-001')]);
    // 걸러진 응원의 날짜는 표시하지 않는다.
    expect(find.text('2026년 12월 2일 수요일'), findsNothing);
    expect(find.text('2026년 12월 1일 화요일'), findsOneWidget);

    await tapText(tester, '좋아요');
    expect(shownPhrases(tester), all);

    await tapText(tester, '좋아요');
    await tapText(tester, '전체');
    expect(shownPhrases(tester), all);
  });

  testWidgets('좌우로 쓸면 전체와 좋아요가 바뀌고, 새 목록이 그 방향으로 들어온다', (tester) async {
    await finishOnboarding();
    await like(await insertHistory('advice-001', DateTime(2026, 12, 1, 8)));
    await insertHistory('advice-002', DateTime(2026, 12, 2, 8));
    await pumpApp(tester);
    await openHistory(tester);
    final all = [textOf('advice-002'), textOf('advice-001')];
    final liked = findPhrase(textOf('advice-001'));

    Future<void> swipe(double dx, {required bool fromRight}) async {
      await tester.drag(find.byType(ListView), Offset(dx, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final entering = tester.getTopLeft(liked).dx;
      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(liked).dx;
      expect(entering, fromRight ? greaterThan(settled) : lessThan(settled));
    }

    await swipe(-200, fromRight: true);
    expect(shownPhrases(tester), [textOf('advice-001')]);

    // 끝에서 더 쓸어도 그대로다.
    await tester.drag(find.byType(ListView), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(shownPhrases(tester), [textOf('advice-001')]);

    await swipe(200, fromRight: false);
    expect(shownPhrases(tester), all);

    // 짧게 쓴 것은 무시한다.
    await tester.drag(find.byType(ListView), const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(shownPhrases(tester), all);
  });

  testWidgets('좋아요한 응원이 없으면 안내를 보여주고, 전체 기록으로 돌아갈 수 있다', (tester) async {
    await finishOnboarding();
    await insertHistory('advice-001', DateTime(2026, 12, 1, 8));
    await pumpApp(tester);
    await openHistory(tester);

    await tapText(tester, '좋아요');
    expect(find.text('아직 좋아요를 누른 응원이 없어요'), findsOneWidget);
    expect(find.byType(PhraseText), findsNothing);

    await tapText(tester, '전체 기록 보기');
    expect(shownPhrases(tester), [textOf('advice-001')]);
  });

  testWidgets('좋아요만 보는 중에 좋아요를 취소하면 목록에서 빠진다', (tester) async {
    await finishOnboarding();
    await like(await insertHistory('advice-001', DateTime(2026, 12, 1, 8)));
    await pumpApp(tester);
    await openHistory(tester);
    await tapText(tester, '좋아요');

    await tester.tap(findPhrase(firstPhrase));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('좋아요 취소'));
    await tester.tap(find.byTooltip('좋아요 취소'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('아직 좋아요를 누른 응원이 없어요'), findsOneWidget);
  });

  testWidgets('좋아요한 응원이 여러 페이지여도 모두 나온다', (tester) async {
    await finishOnboarding();
    final ids = await insertManyHistory(historyPageSize * 3);
    // 하나 걸러 좋아요를 눌러 45개를 만든다.
    for (var i = 0; i < ids.length; i += 2) {
      await like(ids[i]);
    }
    await pumpApp(tester);
    await openHistory(tester);
    await tapText(tester, '좋아요');

    expect(await scrollToEnd(tester, 200), {
      for (var i = 0; i < ids.length; i += 2) phrases[i].text,
    });
  });

  testWidgets('뒤쪽 기록에 반응하고 돌아오면 바로 표시되고 스크롤 위치가 유지된다', (tester) async {
    await finishOnboarding();
    final ids = await insertManyHistory(historyPageSize * 3);
    await pumpApp(tester);
    await openHistory(tester);
    final target = findPhrase(phrases[45].text);
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find.descendant(
        of: historyList,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    final offset = historyPosition(tester).pixels;
    expect(offset, greaterThan(0));

    await tester.tap(target);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect((await db.select(db.reactions).getSingle()).cheerId, ids[45]);
    expect(likeMarks, findsOneWidget);
    expect(historyPosition(tester).pixels, offset);
  });

  testWidgets('기록을 보는 중에 새 응원이 오면 맨 위에 나오고 빠지는 항목이 없다', (tester) async {
    await finishOnboarding();
    await insertManyHistory(historyPageSize);
    await pumpApp(tester);
    await openHistory(tester);
    await insertHistory(phrases[historyPageSize].id, DateTime(2026, 12, 2));
    await tester.pumpAndSettle();

    expect(
      tester.widget<PhraseText>(find.byType(PhraseText).first).text,
      phrases[historyPageSize].text,
    );
    expect(await scrollToEnd(tester, 200), {
      for (final phrase in phrases.take(historyPageSize + 1)) phrase.text,
    });
  });

  testWidgets('페이지를 읽는 동안과 실패했을 때를 표시하고, 누르면 다시 읽는다', (tester) async {
    await finishOnboarding();
    await insertHistory('advice-001', DateTime(2026, 12, 1, 8));
    final entry = (
      cheer: await db.select(db.cheers).getSingle(),
      phrase: phrases.firstWhere((p) => p.id == 'advice-001'),
      reaction: null,
    );
    var page = StreamController<List<HistoryItem>>();
    await pumpApp(
      tester,
      overrides: [historyPageProvider.overrideWith((ref, _) => page.stream)],
    );
    await openHistory(tester);
    expect(find.text('불러오는 중…'), findsOneWidget);

    page.addError(Exception('읽기 실패'));
    await tester.pumpAndSettle();
    const failed = '불러오지 못했습니다. 눌러서 다시 시도하세요.';
    expect(find.text(failed), findsOneWidget);

    page = StreamController()..add([(entry: entry, startsDate: true)]);
    await tapText(tester, failed);
    expect(findPhrase(firstPhrase), findsOneWidget);
    expect(find.text(failed), findsNothing);
  });

  testWidgets('홈은 앱에 문구가 없는 응원을 건너뛰고 최근 응원을 보여준다', (tester) async {
    await finishOnboarding();
    await insertHistory('advice-002', DateTime(2026, 11, 30, 8));
    await insertHistory('advice-001', DateTime(2026, 12, 1, 8));
    await insertHistory('없는-문구', DateTime(2026, 12, 2, 8));
    await pumpApp(tester);
    expect(findPhrase(firstPhrase), findsOneWidget);
    expect(find.byType(PhraseText), findsOneWidget);
  });

  testWidgets('응원에 반응하고 홈으로 돌아오면 경험치가 올라 있다', (tester) async {
    await finishOnboarding();
    final id = await insertCheer();
    await pumpApp(tester);
    expect(find.text('레벨 1'), findsOneWidget);
    expect(find.text('경험치 0 / 100'), findsOneWidget);

    gateway.tap(id);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('좋아요'));
    await tester.tap(find.byTooltip('좋아요'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('경험치 5 / 100'), findsOneWidget);
  });

  testWidgets('레벨 5와 10이 되면 캐릭터 외형이 바뀐다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    expect(shownImage(tester), 'assets/images/character/stage_1.png');

    Future<void> grant(int amount) async {
      await db
          .into(db.xpGrants)
          .insert(
            XpGrantsCompanion.insert(
              cheerId: await insertCheer(),
              kind: XpKind.reply,
              amount: amount,
              grantedAt: DateTime(2026, 12, 1),
            ),
          );
      await tester.pumpAndSettle();
    }

    await grant(390);
    expect(shownImage(tester), 'assets/images/character/stage_1.png');
    expect(find.text('레벨 4'), findsOneWidget);
    expect(find.text('경험치 90 / 100'), findsOneWidget);

    await grant(10);
    expect(shownImage(tester), 'assets/images/character/stage_2.png');
    expect(find.text('레벨 5'), findsOneWidget);
    expect(find.text('경험치 0 / 100'), findsOneWidget);

    await grant(500);
    expect(shownImage(tester), 'assets/images/character/stage_3.png');
    expect(find.text('레벨 10'), findsOneWidget);
    expect(find.text('경험치 0 / 100'), findsOneWidget);
  });

  testWidgets('홈의 캐릭터는 단계가 오를수록 커지고, 항상 카드 위에 앉아 있다', (tester) async {
    tester.view
      ..physicalSize = const Size(384, 832)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await finishOnboarding();
    await pumpApp(tester);

    for (final (xp, size) in [(0, 240.0), (400, 270.0), (500, 300.0)]) {
      if (xp > 0) {
        await db
            .into(db.xpGrants)
            .insert(
              XpGrantsCompanion.insert(
                cheerId: await insertCheer(),
                kind: XpKind.reply,
                amount: xp,
                grantedAt: DateTime(2026, 12, 1),
              ),
            );
        await tester.pumpAndSettle();
      }
      final character = tester.getRect(find.byType(Image));
      final card = tester.getRect(find.byType(LatestCheerCard));
      expect(character.size, Size.square(size));
      expect(character.bottom - card.top, 22);
      expect(character.center.dx, card.center.dx);
    }
  });

  testWidgets('아래쪽 탭은 시스템 버튼과 떨어져 있고, 지금 탭을 알려준다', (tester) async {
    tester.view
      ..physicalSize = const Size(384, 832)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(bottom: 48)
      ..viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await finishOnboarding();
    await pumpApp(tester);

    final tabs = tester.getRect(
      find.ancestor(of: find.text('홈'), matching: find.byType(GlassCard)),
    );
    expect((tabs.left, tabs.width, tabs.height), (16, 384 - 32, 64));
    expect(tabs.bottom, 832 - 48 - 12);

    Matcher selected(bool value) =>
        isSemantics(isButton: true, isSelected: value, hasTapAction: true);
    expect(tester.getSemantics(find.text('홈')), selected(true));
    expect(tester.getSemantics(find.text('기록')), selected(false));

    await tapText(tester, '기록');
    expect(tester.getSemantics(find.text('홈')), selected(false));
    expect(tester.getSemantics(find.text('기록').last), selected(true));
  });

  testWidgets('탭을 누르면 선택 표시가 그 탭으로 미끄러져 붙는다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    final marker = find.byKey(const Key('tab-marker'));
    double markerX() => tester.getCenter(marker).dx;
    double tabX(String label) => tester
        .getCenter(
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is TextButton),
          ),
        )
        .dx;
    final home = tabX('홈');
    final settings = tabX('설정');
    expect(markerX(), moreOrLessEquals(home));

    await tester.tap(find.text('설정'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(markerX(), allOf(greaterThan(home), lessThan(settings)));
    await tester.pumpAndSettle();
    expect(markerX(), moreOrLessEquals(settings));
  });

  testWidgets('탭 막대를 밀면 옆 탭으로 가고, 끝에서는 반대쪽 끝으로 간다', (tester) async {
    await finishOnboarding();
    await pumpApp(tester);
    Future<void> swipe(double dx) async {
      await tester.drag(find.byType(BottomTabs), Offset(dx, 0));
      await tester.pumpAndSettle();
    }

    String location() =>
        tester.widget<BottomTabs>(find.byType(BottomTabs)).location;

    await swipe(-49);
    expect(location(), AppRoutes.home);
    await swipe(-50);
    expect(location(), AppRoutes.history);
    await swipe(-50);
    expect(location(), AppRoutes.settings);
    await swipe(-50);
    expect(location(), AppRoutes.home);
    await swipe(50);
    expect(location(), AppRoutes.settings);
  });

  testWidgets('홈의 내용은 탭 뒤로 지나가고, 끝까지 내리면 탭에 가려지지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await finishOnboarding();
    await insertCheer();
    await pumpApp(tester);
    final tabs = tester.getRect(find.byType(BottomTabs));
    final scroll = find.byType(CustomScrollView);
    expect(tester.getRect(scroll).bottom, 640);

    await tester.drag(scroll, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(LatestCheerCard)).bottom,
      lessThan(tabs.top),
    );
  });

  // 내용이 늘어나는 동안에는 유리 카드가 뒤의 풍경을 흐리게 만들지 못한다.
  testWidgets('스크롤이 끝에 닿은 뒤 더 밀어도 카드가 늘어나지 않는다', (tester) async {
    await finishOnboarding();
    await insertCheer();
    await pumpApp(tester);

    for (final tab in ['홈', '기록', '설정']) {
      await tapText(tester, tab);
      final card = find
          .descendant(
            of: find.byType(Scrollable),
            matching: find.byType(GlassCard),
          )
          .first;
      final before = tester.getRect(card);

      final gesture = await tester.startGesture(tester.getCenter(card));
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(0, 40));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.getRect(card), before, reason: tab);
      await gesture.up();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('설정을 끝까지 내리면 버전 카드가 탭과 떨어져 있다', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await finishOnboarding();
    await pumpApp(tester);
    await tapText(tester, '설정');
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();

    final card = find.ancestor(
      of: find.byType(UpdateTile),
      matching: find.byType(GlassCard),
    );
    final tabs = tester.getRect(find.byType(BottomTabs));
    expect(tabs.top - tester.getRect(card).bottom, 24);
  });

  testWidgets('답장한 뒤에도 홈의 경험치와 답장 버튼이 스크롤 없이 보인다', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await finishOnboarding();
    final id = await insertCheer();
    final options = replyOptionsFor(id);
    await pumpApp(tester);
    await tapText(tester, options.first);

    final tabs = tester.getRect(find.byType(BottomTabs));
    for (final finder in [
      find.byType(LinearProgressIndicator),
      find.text(options.last),
      find.byType(TextField),
    ]) {
      final rect = tester.getRect(finder);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThan(tabs.top));
    }

    // 직접 쓴 답장도 탭에 가려지지 않는다.
    await tester.enterText(find.byType(TextField), '고마워');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final close = find.byTooltip('답장 지우기');
    expect(tester.getRect(close).bottom, lessThan(tabs.top));
  });

  testWidgets('모든 캐릭터 그림이 앱에 포함되어 있다', (tester) async {
    await tester.runAsync(() async {
      for (var stage = 1; stage <= 3; stage++) {
        final data = await rootBundle.load(
          'assets/images/character/stage_$stage.png',
        );
        final image = await decodeImageFromList(data.buffer.asUint8List());
        expect((image.width, image.height), (724, 724));
        image.dispose();
      }
    });
  });

  testWidgets('문구는 띄어쓰기에서만 줄이 바뀌고, 원래 문구를 읽어준다', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 100,
            child: PhraseText('가나다라 마바사아', style: TextStyle(fontSize: 20)),
          ),
        ),
      ),
    );
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.semanticsLabel, '가나다라 마바사아');
    expect(text.data!.replaceAll('\u2060', ''), '가나다라 마바사아');
    for (final word in text.data!.split(' ')) {
      expect(word, word.replaceAll('\u2060', '').split('').join('\u2060'));
    }
  });

  testWidgets('문구 JSON이 앱에 포함되어 있다', (tester) async {
    // 50KB가 넘는 파일은 별도 isolate에서 읽으므로 runAsync가 필요하다.
    final raw = await tester.runAsync(
      () => rootBundle.loadString('assets/content/cheers.json'),
    );
    expect(jsonDecode(raw!) as List, hasLength(3600));
  });

  group('내 문구', () {
    Future<List<(int, String)>> mine() async => [
      for (final a in await db.select(db.notificationSettings).get())
        if (a.phrase case final phrase?) (a.minuteOfDay, phrase),
    ];

    Future<void> insertPhrase(int minute, String phrase) => db
        .into(db.notificationSettings)
        .insert(
          NotificationSettingsCompanion.insert(
            minuteOfDay: minute,
            style: CheerStyle.comfort,
            phrase: Value(phrase),
          ),
        );

    Future<void> openPhrases(WidgetTester tester) async {
      await tapText(tester, '설정');
      await tester.scrollUntilVisible(
        find.textContaining('내 문구 '),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.textContaining('내 문구 '));
    }

    /// 예약을 미루는 타이머를 끝낸다.
    Future<void> finishSync(WidgetTester tester) async {
      await tester.pump(syncDelay);
      await tester.pumpAndSettle();
    }

    testWidgets('설정에서 목록을 열어 문구를 추가, 수정, 삭제한다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester);
      await openPhrases(tester);

      await tapText(tester, '+ 문구 추가');
      await tester.enterText(find.byType(TextField), '  내가 쓴 말  ');
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('저장'));
      await finishSync(tester);
      expect([for (final (_, p) in await mine()) p], ['내가 쓴 말']);
      expect(gateway.texts.values, contains('내가 쓴 말'));
      expect(findPhrase('내가 쓴 말'), findsOneWidget);

      await tapVisible(tester, find.byTooltip('문구 수정'));
      await tester.enterText(find.byType(TextField), '고친 말');
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('저장'));
      await finishSync(tester);
      expect([for (final (_, p) in await mine()) p], ['고친 말']);
      expect(gateway.texts.values, contains('고친 말'));

      await tapVisible(tester, find.byTooltip('문구 삭제'));
      await finishSync(tester);
      expect(await mine(), isEmpty);
      expect(findPhrase('고친 말'), findsNothing);
    });

    testWidgets('빈 문구는 저장할 수 없다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester);
      await openPhrases(tester);
      await tapText(tester, '+ 문구 추가');
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '저장'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('문구 추가와 저장을 빠르게 두 번 눌러도 한 번만 실행된다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester);
      await openPhrases(tester);

      final add = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '+ 문구 추가'),
      );
      add.onPressed!();
      add.onPressed!();
      await tester.pumpAndSettle();
      expect(find.text('새 문구'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await tester.enterText(find.byType(TextField), '한 번만 저장');
      await tester.pumpAndSettle();
      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '저장'),
      );
      save.onPressed!();
      save.onPressed!();
      await tester.pumpAndSettle();
      await finishSync(tester);
      expect([for (final (_, p) in await mine()) p], ['한 번만 저장']);
      // 창이 한 번만 닫혀 목록에 남아 있다.
      expect(find.text('+ 문구 추가'), findsOneWidget);
    });

    testWidgets('다른 알림이 있는 시간은 건너뛴다', (tester) async {
      await finishOnboarding();
      await insertPhrase(14 * 60 + 30, '말');
      await pumpApp(tester);
      await openPhrases(tester);
      await tapVisible(tester, find.byTooltip('문구 수정'));
      // 15:00에는 기본 알림이 있다.
      await tapVisible(tester, find.byTooltip('30분 뒤로'));
      await tapVisible(tester, find.text('저장'));
      await finishSync(tester);
      expect(await mine(), [(15 * 60 + 30, '말')]);
    });

    testWidgets('알림이 10개면 추가할 수 없다', (tester) async {
      await finishOnboarding();
      for (var i = 0; i < 7; i++) {
        await insertPhrase(60 * i, '말 $i');
      }
      await pumpApp(tester);
      await openPhrases(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '알림은 10개까지예요'),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('목록에서 뒤로 가면 설정으로 온다', (tester) async {
      await finishOnboarding();
      await pumpApp(tester);
      await openPhrases(tester);
      expect(find.text('+ 문구 추가'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('+ 문구 추가'), findsNothing);
      expect(find.text('설정'), findsWidgets);
      expect(find.byType(HomeScreen), findsNothing);
    });

    testWidgets('시계에서 내 문구 알림은 스타일 대신 문구를 보여준다', (tester) async {
      await finishOnboarding();
      await insertPhrase(60, '시계의 말');
      await pumpApp(tester);
      await tapText(tester, '설정');
      expect(findPhrase('시계의 말'), findsOneWidget);
      expect(find.text('응원의 말'), findsNothing);
      expect(alarmButton('오전 1:00 내 문구 알림'), findsOneWidget);
    });

    testWidgets('받은 내 문구는 홈, 기록, 상세 화면에 보인다', (tester) async {
      await finishOnboarding();
      await db
          .into(db.cheers)
          .insert(
            CheersCompanion.insert(
              phraseId: 'custom',
              customText: const Value('받은 내 말'),
              scheduledAt: DateTime(2026, 12, 1, 8),
              status: const Value(CheerStatus.sent),
            ),
          );
      await pumpApp(tester);
      expect(findPhrase('받은 내 말'), findsOneWidget);

      await tapText(tester, '기록');
      await tester.tap(findPhrase('받은 내 말'));
      await tester.pumpAndSettle();
      expect(find.text('도착한 응원'), findsOneWidget);
      expect(findPhrase('받은 내 말'), findsOneWidget);
    });
  });
}
