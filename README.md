# 응원할게 (cheerful)

정해둔 시간에 응원 알림을 먼저 보내주는 Android 앱. 기획 내용은 `docs/`에, 설계 결정 기록은 [`docs/adr/`](docs/adr/README.md)에 있다.

## 실행

```sh
flutter pub get
dart run build_runner build   # DB 테이블을 바꾼 뒤 코드 다시 생성
flutter run       # 연결된 Android 기기 또는 에뮬레이터에서 실행
flutter analyze   # 코드 검사
flutter test      # 테스트
```

push 전에 아래 명령으로 코드 검사, 테스트, 릴리스 APK 빌드를 직접 실행한다. PR을 올려도 자동으로 검사하지 않는다([ADR-006](docs/adr/006-CI-로컬-실행.md)). 여기서 만든 APK는 빌드 확인용이며 배포하지 않는다.

```sh
flutter pub get --enforce-lockfile && flutter analyze && flutter test && flutter build apk --release
```

## 릴리스

`pubspec.yaml`의 버전을 올려 `main`에 머지한 뒤 `v1.2.0`처럼 같은 버전의 태그를 푸시하면, GitHub Actions가 APK를 빌드해 릴리스로 게시한다([`release.yml`](.github/workflows/release.yml)). 앱이 이 릴리스로 업데이트하므로, [지켜야 할 조건](docs/adr/005-GitHub-릴리스로-앱-내-업데이트.md#릴리스할-때-지켜야-할-것)이 틀리면 게시되지 않는다.

## 폴더 구조

```
lib/
  main.dart     앱 시작점
  app/          앱 전체 설정 (테마, 화면 이동)
  data/         로컬 DB, 응원 문구
  notifications/ 알림 예약
  features/     기능별 폴더 (onboarding, home, cheer, history, settings, update)
assets/content/ 응원 문구 JSON
assets/images/  캐릭터 그림 (1~3단계)
test/           테스트
```

- 상태 관리: Riverpod
- 화면 이동: go_router
- 로컬 DB: SQLite + Drift

## 라이선스

소스 코드는 [PolyForm Noncommercial 1.0.0](LICENSE)으로 공개합니다. 비상업적 목적이면 자유롭게 쓰고, 고치고, 배포할 수 있습니다. **상업적 사용은 허용하지 않습니다.**

외부 라이브러리에는 각 라이브러리의 라이선스가 적용됩니다.
