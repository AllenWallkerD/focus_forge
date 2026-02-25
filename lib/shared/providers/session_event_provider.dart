import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionEventNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

/// Incremented each time a focus session completes.
/// City and other features watch this to refresh.
final sessionCompletedProvider =
    NotifierProvider<SessionEventNotifier, int>(() {
  return SessionEventNotifier();
});
