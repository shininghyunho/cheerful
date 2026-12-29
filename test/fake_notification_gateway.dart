import 'package:cheerful/notifications/notification_gateway.dart';

class FakeNotificationGateway implements NotificationGateway {
  /// 기기에 실제로 등록된 알람.
  final Map<int, DateTime> scheduled = {};

  /// 알림 패키지의 예약 목록. 알람이 사라져도 남는다.
  final Set<int> pending = {};
  int scheduleCalls = 0;
  int? launchedBy;
  bool enabled = true;
  bool grantOnRequest = true;
  int settingsOpened = 0;
  late void Function(int cheerId) tap;

  @override
  Future<void> initialize({required void Function(int) onTap}) async =>
      tap = onTap;

  @override
  Future<int?> launchCheerId() async => launchedBy;

  @override
  Future<bool> requestPermission() async => enabled = grantOnRequest;

  @override
  Future<bool> areNotificationsEnabled() async => enabled;

  @override
  Future<void> openSystemSettings() async => settingsOpened++;

  @override
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
  }) async {
    scheduleCalls++;
    pending.add(cheerId);
    scheduled[cheerId] = at;
  }

  @override
  Future<Set<int>> pendingCheerIds() async => {...pending};

  @override
  Future<Set<int>> registeredCheerIds(List<int> cheerIds) async =>
      cheerIds.where(scheduled.containsKey).toSet();

  @override
  Future<void> cancel(int cheerId) async {
    pending.remove(cheerId);
    scheduled.remove(cheerId);
  }

  @override
  Future<void> cancelAllPending() async {
    scheduled.removeWhere((id, _) => pending.contains(id));
    pending.clear();
  }
}
