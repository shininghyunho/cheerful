import 'package:cheerful/notifications/notification_gateway.dart';

class FakeNotificationGateway implements NotificationGateway {
  final Map<int, DateTime> scheduled = {};
  int? launchedBy;
  late void Function(int cheerId) tap;

  @override
  Future<void> initialize({required void Function(int) onTap}) async =>
      tap = onTap;

  @override
  Future<int?> launchCheerId() async => launchedBy;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule({
    required int cheerId,
    required String text,
    required DateTime at,
  }) async => scheduled[cheerId] = at;

  @override
  Future<Set<int>> pendingCheerIds() async => scheduled.keys.toSet();

  @override
  Future<void> cancel(int cheerId) async => scheduled.remove(cheerId);
}
