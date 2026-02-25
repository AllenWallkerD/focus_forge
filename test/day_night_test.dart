import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/day_night_state.dart';

void main() {
  group('DayNightState.fromHour', () {
    test('5am is dawn', () {
      final state = DayNightState.fromHour(5);
      expect(state.timeOfDay, TimeOfDay.dawn);
      expect(state.tintOpacity, 0.08);
      expect(state.showStars, false);
    });

    test('7am is dawn', () {
      final state = DayNightState.fromHour(7);
      expect(state.timeOfDay, TimeOfDay.dawn);
    });

    test('8am is day', () {
      final state = DayNightState.fromHour(8);
      expect(state.timeOfDay, TimeOfDay.day);
      expect(state.tintOpacity, 0.0);
    });

    test('12pm is day', () {
      final state = DayNightState.fromHour(12);
      expect(state.timeOfDay, TimeOfDay.day);
    });

    test('16pm is day', () {
      final state = DayNightState.fromHour(16);
      expect(state.timeOfDay, TimeOfDay.day);
    });

    test('17pm is dusk', () {
      final state = DayNightState.fromHour(17);
      expect(state.timeOfDay, TimeOfDay.dusk);
      expect(state.tintOpacity, 0.12);
    });

    test('19pm is dusk', () {
      final state = DayNightState.fromHour(19);
      expect(state.timeOfDay, TimeOfDay.dusk);
    });

    test('20pm is night', () {
      final state = DayNightState.fromHour(20);
      expect(state.timeOfDay, TimeOfDay.night);
      expect(state.tintOpacity, 0.25);
      expect(state.showStars, true);
    });

    test('0am is night', () {
      final state = DayNightState.fromHour(0);
      expect(state.timeOfDay, TimeOfDay.night);
      expect(state.showStars, true);
    });

    test('4am is night', () {
      final state = DayNightState.fromHour(4);
      expect(state.timeOfDay, TimeOfDay.night);
    });
  });

  group('TimeOfDay enum', () {
    test('has 4 values', () {
      expect(TimeOfDay.values.length, 4);
    });
  });
}
