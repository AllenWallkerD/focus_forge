import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WeatherType { clear, rain, snow, cloudy }

class WeatherState {
  final WeatherType type;
  final DateTime nextChange;

  const WeatherState({
    this.type = WeatherType.clear,
    required this.nextChange,
  });

  bool get isActive => type != WeatherType.clear;
}

class WeatherNotifier extends Notifier<WeatherState> {
  final _rng = Random();

  @override
  WeatherState build() {
    return WeatherState(nextChange: _nextChangeTime());
  }

  /// Called periodically (e.g., every 30s) to maybe change weather.
  void tick() {
    if (DateTime.now().isAfter(state.nextChange)) {
      // 40% chance clear, 25% rain, 15% snow, 20% cloudy
      final roll = _rng.nextDouble();
      WeatherType newType;
      if (roll < 0.40) {
        newType = WeatherType.clear;
      } else if (roll < 0.65) {
        newType = WeatherType.rain;
      } else if (roll < 0.80) {
        newType = WeatherType.snow;
      } else {
        newType = WeatherType.cloudy;
      }

      state = WeatherState(
        type: newType,
        nextChange: _nextChangeTime(),
      );
    }
  }

  DateTime _nextChangeTime() {
    // 5–10 minutes from now
    final minutes = 5 + _rng.nextInt(6);
    return DateTime.now().add(Duration(minutes: minutes));
  }
}

final weatherProvider =
    NotifierProvider<WeatherNotifier, WeatherState>(() => WeatherNotifier());
