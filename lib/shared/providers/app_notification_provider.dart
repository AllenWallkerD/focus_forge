import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppNotification {
  final String message;
  final bool isError;

  const AppNotification(this.message, {this.isError = false});
}

class AppNotificationNotifier extends Notifier<AppNotification?> {
  @override
  AppNotification? build() => null;

  void show(String message, {bool isError = false}) {
    state = AppNotification(message, isError: isError);
  }

  void clear() => state = null;
}

final appNotificationProvider =
    NotifierProvider<AppNotificationNotifier, AppNotification?>(() {
  return AppNotificationNotifier();
});
