import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/analytics/domain/analytics_state.dart';

void main() {
  final now = DateTime.now();

  SessionRecord _session({
    String type = 'pomodoro',
    int minutes = 25,
    int xp = 50,
    int daysAgo = 0,
  }) {
    return SessionRecord(
      id: 'test-${now.millisecondsSinceEpoch}-$daysAgo-$type',
      type: type,
      durationMinutes: minutes,
      xpEarned: xp,
      startedAt: now.subtract(Duration(days: daysAgo)),
    );
  }

  group('AnalyticsState defaults', () {
    test('empty state has zero aggregates', () {
      const state = AnalyticsState(sessions: [], isLoading: false);
      expect(state.totalSessions, 0);
      expect(state.totalXp, 0);
      expect(state.totalMinutes, 0);
      expect(state.pomodoroCount, 0);
      expect(state.customCount, 0);
      expect(state.deepWorkCount, 0);
    });
  });

  group('AnalyticsState aggregates', () {
    test('totalSessions counts all sessions', () {
      final state = AnalyticsState(
        sessions: [
          _session(type: 'pomodoro'),
          _session(type: 'custom'),
          _session(type: 'deep_work'),
        ],
        isLoading: false,
      );
      expect(state.totalSessions, 3);
    });

    test('totalXp sums all xp', () {
      final state = AnalyticsState(
        sessions: [
          _session(xp: 50),
          _session(xp: 100),
          _session(xp: 250),
        ],
        isLoading: false,
      );
      expect(state.totalXp, 400);
    });

    test('totalMinutes sums all durations', () {
      final state = AnalyticsState(
        sessions: [
          _session(minutes: 25),
          _session(minutes: 45),
          _session(minutes: 90),
        ],
        isLoading: false,
      );
      expect(state.totalMinutes, 160);
    });

    test('type counts filter correctly', () {
      final state = AnalyticsState(
        sessions: [
          _session(type: 'pomodoro'),
          _session(type: 'pomodoro'),
          _session(type: 'custom'),
          _session(type: 'deep_work'),
          _session(type: 'deep_work'),
          _session(type: 'deep_work'),
        ],
        isLoading: false,
      );
      expect(state.pomodoroCount, 2);
      expect(state.customCount, 1);
      expect(state.deepWorkCount, 3);
    });
  });

  group('AnalyticsState.weeklyMinutes', () {
    test('empty sessions gives all-zero week', () {
      const state = AnalyticsState(sessions: [], isLoading: false);
      final weekly = state.weeklyMinutes;
      expect(weekly.length, 7);
      for (int i = 0; i < 7; i++) {
        expect(weekly[i], 0);
      }
    });

    test('today session goes into day 0', () {
      final state = AnalyticsState(
        sessions: [_session(daysAgo: 0, minutes: 25)],
        isLoading: false,
      );
      expect(state.weeklyMinutes[0], 25);
    });

    test('yesterday session goes into day 1', () {
      final state = AnalyticsState(
        sessions: [_session(daysAgo: 1, minutes: 30)],
        isLoading: false,
      );
      expect(state.weeklyMinutes[1], 30);
    });

    test('session from 8 days ago is excluded', () {
      final state = AnalyticsState(
        sessions: [_session(daysAgo: 8, minutes: 60)],
        isLoading: false,
      );
      final weekly = state.weeklyMinutes;
      final total = weekly.values.fold(0, (sum, v) => sum + v);
      expect(total, 0);
    });

    test('multiple sessions on same day are summed', () {
      final state = AnalyticsState(
        sessions: [
          _session(daysAgo: 2, minutes: 25),
          _session(daysAgo: 2, minutes: 45),
        ],
        isLoading: false,
      );
      expect(state.weeklyMinutes[2], 70);
    });
  });

  group('SessionRecord.typeLabel', () {
    test('pomodoro label', () {
      expect(_session(type: 'pomodoro').typeLabel, 'Pomodoro');
    });

    test('custom label', () {
      expect(_session(type: 'custom').typeLabel, 'Custom');
    });

    test('deep_work label', () {
      expect(_session(type: 'deep_work').typeLabel, 'Deep Work');
    });

    test('unknown type returns raw value', () {
      expect(_session(type: 'unknown').typeLabel, 'unknown');
    });
  });

  group('AnalyticsState.copyWith', () {
    test('preserves unchanged fields', () {
      final state = AnalyticsState(
        sessions: [_session()],
        isLoading: false,
        error: 'test',
      );
      final copied = state.copyWith(isLoading: true);
      expect(copied.isLoading, true);
      expect(copied.sessions.length, 1);
      // error should be null when not passed (nullable reset behavior)
    });
  });
}
