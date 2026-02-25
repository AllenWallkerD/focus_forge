import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../timer/presentation/timer_screen.dart';
import '../../city/presentation/city_screen.dart';
import '../../analytics/presentation/analytics_screen.dart';
import '../../settings/presentation/profile_screen.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../timer/domain/timer_notifier.dart';
import '../../timer/domain/timer_state.dart';
import '../../../services/notification_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  final _screens = const [
    TimerScreen(),
    CityScreen(),
    AnalyticsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final timerNotifier = ref.read(timerProvider.notifier);
    final timerState = ref.read(timerProvider);
    final notifications = ref.read(notificationServiceProvider);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (timerState.status == TimerStatus.running) {
        if (timerState.isBreak) {
          timerNotifier.onBreakBackgrounded(notifications);
        } else {
          timerNotifier.autoPause();
        }
      }
    } else if (state == AppLifecycleState.resumed) {
      final current = ref.read(timerProvider);
      if (current.isBreak) {
        timerNotifier.onBreakResumed(notifications);
      } else {
        timerNotifier.autoResume();
      }
    }
  }

  void _onTabChanged(int index) {
    final timerNotifier = ref.read(timerProvider.notifier);
    final timerState = ref.read(timerProvider);

    // Leaving Focus tab while work session is running → auto-pause.
    if (_currentIndex == 0 &&
        index != 0 &&
        timerState.status == TimerStatus.running &&
        !timerState.isBreak) {
      timerNotifier.autoPause();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Timer paused — return to Focus tab to resume'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    }

    // Returning to Focus tab → auto-resume (only if auto-paused).
    if (index == 0 && _currentIndex != 0) {
      timerNotifier.autoResume();
    }

    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final timerState = ref.watch(timerProvider);

    ref.listen<AppNotification?>(appNotificationProvider, (prev, next) {
      if (next != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: next.isError ? Colors.red.shade700 : null,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
        ref.read(appNotificationProvider.notifier).clear();
      }
    });

    final showFocusBadge = timerState.status == TimerStatus.paused &&
        _currentIndex != 0 &&
        !timerState.isBreak;

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
        showFocusBadge: showFocusBadge,
      ),
    );
  }
}
