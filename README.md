# 응원의 한마디 (cheerful)

정해둔 시간에 응원 알림을 먼저 보내주는 Android 앱. 기획 내용은 `docs/`에 있다.

## 실행

```sh
flutter pub get
flutter run       # 연결된 Android 기기 또는 에뮬레이터에서 실행
flutter analyze   # 코드 검사
flutter test      # 테스트
```

## 폴더 구조

```
lib/
  main.dart     앱 시작점
  app/          앱 전체 설정 (테마, 화면 이동)
  features/     기능별 폴더 (home, history, settings)
assets/content/ 응원 문구 JSON
test/           테스트
```

- 상태 관리: Riverpod
- 화면 이동: go_router
