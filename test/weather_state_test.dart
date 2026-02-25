import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/weather_state.dart';

void main() {
  group('WeatherState', () {
    test('default state is clear', () {
      final state = WeatherState(nextChange: DateTime.now());
      expect(state.type, WeatherType.clear);
    });

    test('clear weather is not active', () {
      final state =
          WeatherState(type: WeatherType.clear, nextChange: DateTime.now());
      expect(state.isActive, false);
    });

    test('rain weather is active', () {
      final state =
          WeatherState(type: WeatherType.rain, nextChange: DateTime.now());
      expect(state.isActive, true);
    });

    test('snow weather is active', () {
      final state =
          WeatherState(type: WeatherType.snow, nextChange: DateTime.now());
      expect(state.isActive, true);
    });

    test('cloudy weather is active', () {
      final state =
          WeatherState(type: WeatherType.cloudy, nextChange: DateTime.now());
      expect(state.isActive, true);
    });
  });

  group('WeatherType', () {
    test('has 4 values', () {
      expect(WeatherType.values.length, 4);
    });
  });
}
