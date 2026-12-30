import 'dart:convert';
import 'dart:io';

import 'package:cheerful/features/update/release.dart';
import 'package:cheerful/features/update/update_controller.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

const _channel = MethodChannel('cheerful/update');
final _apkBytes = List.generate(200000, (i) => i % 251);

class _Paths extends PathProviderPlatform {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getTemporaryPath() async => dir;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  group('isNewer', () {
    for (final (candidate, current, expected) in [
      ('0.1.2', '0.1.1', true),
      ('0.10.0', '0.9.0', true),
      ('1.0.0', '1.0.0-beta', true),
      ('0.1.1', '0.1.1', false),
      ('0.1.0', '0.1.1', false),
      ('1.0.0-beta', '1.0.0', false),
    ]) {
      test(
        '$candidate > $current → $expected',
        () => expect(isNewer(candidate, current), expected),
      );
    }
  });

  group('Release.fromJson', () {
    Map<String, dynamic> json({String? digest = 'sha256:abc'}) => {
      'tag_name': 'v0.2.0',
      'assets': [
        {'name': 'notes.txt', 'browser_download_url': 'https://example.com/n'},
        {
          'name': 'cheerful-v0.2.0.apk',
          'browser_download_url': 'https://example.com/a.apk',
          'digest': digest,
        },
      ],
    };

    test('태그의 v를 떼고 APK의 주소와 SHA-256 값을 꺼낸다', () {
      final release = Release.fromJson(json());
      expect(release.version, '0.2.0');
      expect(release.url, Uri.parse('https://example.com/a.apk'));
      expect(release.sha256, 'abc');
    });

    test('APK나 SHA-256 값이 없으면 실패한다', () {
      expect(
        () => Release.fromJson({'tag_name': 'v0.2.0', 'assets': <dynamic>[]}),
        throwsStateError,
      );
      expect(() => Release.fromJson(json(digest: null)), throwsFormatException);
    });
  });

  // 실제 HTTP 서버와 파일로 확인한다
  group('UpdateController', () {
    late HttpServer server;
    late Uri latestUrl;
    late Directory dir;
    late ProviderContainer container;
    late String latest;
    late String digest;
    late int apiCalls;
    late int apkDownloads;
    late List<MethodCall> nativeCalls;

    UpdateController controller() =>
        container.read(updateControllerProvider.notifier);
    UpdateState state() => container.read(updateControllerProvider);
    File apk() => File('${dir.path}/update/update.apk');

    // 앱을 새로 켠 것처럼 메모리 상태를 비운다
    void restart({String current = '0.1.1'}) {
      container = ProviderContainer(
        overrides: [
          appVersionProvider.overrideWith((ref) => current),
          updateControllerProvider.overrideWith(
            () => UpdateController(latestUrl: latestUrl),
          ),
        ],
      );
      addTearDown(container.dispose);
    }

    setUp(() async {
      HttpOverrides.global = null; // flutter_test는 모든 요청에 400을 돌려준다
      dir = Directory.systemTemp.createTempSync('update_test');
      PathProviderPlatform.instance = _Paths(dir.path);
      latest = '0.2.0';
      digest = '${sha256.convert(_apkBytes)}';
      apiCalls = 0;
      apkDownloads = 0;
      nativeCalls = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      latestUrl = Uri.parse('http://localhost:${server.port}/latest');
      server.listen((request) {
        final response = request.response;
        if (request.uri.path == '/latest') {
          apiCalls++;
          Map<String, String> asset(String name) => {
            'name': name,
            'browser_download_url': 'http://localhost:${server.port}/$name',
            'digest': 'sha256:$digest',
          };
          response.write(
            jsonEncode({
              'tag_name': 'v$latest',
              'assets': [asset('app.apk')],
            }),
          );
        } else {
          apkDownloads++;
          response.contentLength = _apkBytes.length;
          response.add(_apkBytes);
        }
        response.close();
      });
      binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
        call,
      ) async {
        nativeCalls.add(call);
        return null;
      });
      restart();
    });

    tearDown(() async {
      await server.close(force: true);
      dir.deleteSync(recursive: true);
    });

    test('APK를 받아 설치 화면을 연다', () async {
      final percents = <int>[];
      container.listen(updateControllerProvider, (_, s) {
        if (s.step == UpdateStep.downloading) percents.add(s.percent);
      });
      await controller().run();

      expect(state().step, UpdateStep.ready);
      expect(apk().readAsBytesSync(), _apkBytes);
      expect(percents.last, 100);
      expect(nativeCalls.single.method, 'install');
      expect(nativeCalls.single.arguments, apk().path);
    });

    test('이미 받은 APK는 다시 받지 않고 설치 화면만 연다', () async {
      await controller().run();
      await controller().run();

      expect(apkDownloads, 1);
      expect(nativeCalls.length, 2);
    });

    test('SHA-256이 다르면 파일을 버리고 설치하지 않는다', () async {
      digest = '0' * 64;
      await controller().run();

      expect(state().step, UpdateStep.failed);
      expect(state().error, '업데이트를 내려받지 못했어요.');
      expect(apk().parent.listSync(), isEmpty);
      expect(nativeCalls, isEmpty);
    });

    test('설치 화면을 열지 못하면 이유를 알린다', () async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _channel,
        (_) async => throw PlatformException(code: 'error'),
      );
      await controller().run();

      expect(state().step, UpdateStep.failed);
      expect(state().error, '설치 화면을 열지 못했어요.');
    });

    test('최신 버전이면 내려받지 않는다', () async {
      latest = '0.1.1';
      await controller().run();

      expect(state().step, UpdateStep.latest);
      expect(apkDownloads, 0);
    });

    test('서버에 연결할 수 없으면 오류를 알린다', () async {
      await server.close(force: true);
      await controller().run();

      expect(state().step, UpdateStep.failed);
      expect(state().error, contains('인터넷 연결'));
    });

    test('미루면 앱을 5번째로 열 때마다 다시 제안한다', () async {
      expect(await controller().checkOnOpen(), '0.2.0');
      for (var round = 0; round < 2; round++) {
        await controller().dismiss('0.2.0');
        final proposals = <String?>[];
        for (var i = 0; i < 5; i++) {
          restart();
          proposals.add(await controller().checkOnOpen());
        }
        expect(proposals, [null, null, null, null, '0.2.0']);
      }
    });

    test('미룬 것보다 새로운 버전이 나오면 바로 제안한다', () async {
      await controller().dismiss('0.2.0');
      latest = '0.2.1';
      expect(await controller().checkOnOpen(), '0.2.1');
    });

    test('확인에 실패하면 제안하지 않고, 연 횟수는 유지한다', () async {
      await controller().dismiss('0.2.0');
      for (var i = 0; i < 5; i++) {
        restart();
        latest = 'broken';
        expect(await controller().checkOnOpen(), isNull);
      }
      latest = '0.2.0';
      restart();
      expect(await controller().checkOnOpen(), '0.2.0');
    });

    test('1시간 안에 다시 열면 GitHub에 다시 묻지 않는다', () async {
      await controller().checkOnOpen();
      await controller().checkOnOpen();
      expect(apiCalls, 1);
    });

    test('업데이트를 마치면 받아 둔 APK를 지운다', () async {
      await controller().run();
      restart();
      await controller().checkOnOpen();
      expect(apk().existsSync(), isTrue, reason: '설치 전에는 남긴다');

      restart(current: '0.2.0');
      expect(await controller().checkOnOpen(), isNull);
      expect(apk().existsSync(), isFalse);
    });
  });
}
