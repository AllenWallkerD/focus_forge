import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TimeOfDay { dawn, day, dusk, night }

class DayNightState {
  final TimeOfDay timeOfDay;
  final Color tintColor;
  final double tintOpacity;
  final bool showStars;

  const DayNightState({
    required this.timeOfDay,
    required this.tintColor,
    required this.tintOpacity,
    this.showStars = false,
  });

  static DayNightState fromHour(int hour) {
    if (hour >= 5 && hour < 8) {
      // Dawn: warm orange tint
      return const DayNightState(
        timeOfDay: TimeOfDay.dawn,
        tintColor: Color(0xFFFF8C00),
        tintOpacity: 0.08,
      );
    } else if (hour >= 8 && hour < 17) {
      // Day: clear
      return const DayNightState(
        timeOfDay: TimeOfDay.day,
        tintColor: Color(0x00000000),
        tintOpacity: 0.0,
      );
    } else if (hour >= 17 && hour < 20) {
      // Dusk: purple tint
      return const DayNightState(
        timeOfDay: TimeOfDay.dusk,
        tintColor: Color(0xFF6A0DAD),
        tintOpacity: 0.12,
      );
    } else {
      // Night: deep blue tint + stars
      return const DayNightState(
        timeOfDay: TimeOfDay.night,
        tintColor: Color(0xFF0D1B3A),
        tintOpacity: 0.25,
        showStars: true,
      );
    }
  }
}

class DayNightNotifier extends Notifier<DayNightState> {
  @override
  DayNightState build() {
    return DayNightState.fromHour(DateTime.now().hour);
  }

  /// Called once per minute to check for time-of-day changes.
  void tick() {
    final newState = DayNightState.fromHour(DateTime.now().hour);
    if (newState.timeOfDay != state.timeOfDay) {
      state = newState;
    }
  }
}

final dayNightProvider =
    NotifierProvider<DayNightNotifier, DayNightState>(() => DayNightNotifier());
