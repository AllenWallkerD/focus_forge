import 'package:flutter_riverpod/flutter_riverpod.dart';

class DebugModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void set(bool value) => state = value;
}

final debugModeProvider = NotifierProvider<DebugModeNotifier, bool>(() {
  return DebugModeNotifier();
});
