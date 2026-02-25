import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/timer_constants.dart';
import '../../../shared/providers/debug_mode_provider.dart';
import 'package:pixelarticons/pixel.dart';
import '../../streaks/presentation/streak_card.dart';
import '../domain/timer_state.dart';
import '../domain/timer_notifier.dart';
import '../../../services/sound_service.dart';

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(timerProvider);
    final notifier = ref.read(timerProvider.notifier);
    final sound = ref.read(soundServiceProvider);
    final isDebug = ref.watch(debugModeProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 24),

              // Mode selector
              _ModeSelector(
                currentMode: timer.mode,
                onModeChanged: notifier.setMode,
                enabled: timer.status == TimerStatus.idle && !timer.isBreak,
              ),

              const SizedBox(height: 12),

              // Duration picker for custom / deep work
              if (timer.mode != TimerMode.pomodoro &&
                  timer.status == TimerStatus.idle &&
                  !timer.isBreak)
                _DurationPicker(
                  mode: timer.mode,
                  currentMinutes: timer.durationMinutes,
                  onChanged: timer.mode == TimerMode.custom
                      ? notifier.setCustomDuration
                      : notifier.setDeepWorkDuration,
                ),

              // Streak card (visible when idle)
              if (timer.status == TimerStatus.idle)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: StreakCard(),
                ),

              const Spacer(),

              // Circular timer
              _CircularTimer(
                progress: timer.progress,
                timeDisplay: timer.timeDisplay,
                label: timer.modeLabel,
                isBreak: timer.isBreak,
              ),

              const SizedBox(height: 16),

              // Pomodoro count
              if (timer.mode == TimerMode.pomodoro)
                Text(
                  timer.isBreak
                      ? (timer.pomodoroCount % TimerConstants.pomodorosPerCycle == 0
                          ? 'Long break — you earned it!'
                          : 'Short break')
                      : 'Pomodoro ${timer.pomodoroDisplayCount} / ${TimerConstants.pomodorosPerCycle}',
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontSize: 14,
                  ),
                ),

              // XP preview
              if (!timer.isBreak && timer.status == TimerStatus.idle)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Pixel.coin, color: AppColors.gold, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '+${timer.xpReward} XP  →  ${timer.buildingReward}',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

              const Spacer(),

              // Debug button
              if (isDebug)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: OutlinedButton.icon(
                    onPressed: () => notifier.debugCompleteSession(),
                    icon: const Icon(Pixel.zap, color: AppColors.gold),
                    label: const Text('Debug: Instant +50 XP'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      side: BorderSide(color: AppColors.gold),
                    ),
                  ),
                ),

              // Controls
              _TimerControls(
                status: timer.status,
                onStart: () {
                  sound.playButtonTap();
                  notifier.start();
                },
                onPause: () {
                  sound.playButtonTap();
                  notifier.pause();
                },
                onStop: () {
                  sound.playButtonTap();
                  notifier.stop();
                },
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final TimerMode currentMode;
  final ValueChanged<TimerMode> onModeChanged;
  final bool enabled;

  const _ModeSelector({
    required this.currentMode,
    required this.onModeChanged,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: TimerMode.values.map((mode) {
          final isSelected = mode == currentMode;
          final label = switch (mode) {
            TimerMode.pomodoro => 'Pomodoro',
            TimerMode.custom => 'Custom',
            TimerMode.deepWork => 'Deep Work',
          };

          return Expanded(
            child: GestureDetector(
              onTap: enabled ? () => onModeChanged(mode) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? AppColors.white : AppColors.textLight,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DurationPicker extends StatelessWidget {
  final TimerMode mode;
  final int currentMinutes;
  final ValueChanged<int> onChanged;

  const _DurationPicker({
    required this.mode,
    required this.currentMinutes,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final options = mode == TimerMode.custom
        ? TimerConstants.customDurations
        : TimerConstants.deepWorkDurations;

    return Wrap(
      spacing: 8,
      children: options.map((min) {
        final isSelected = min == currentMinutes;
        return ChoiceChip(
          label: Text('${min}m'),
          selected: isSelected,
          onSelected: (_) => onChanged(min),
          selectedColor: AppColors.primary,
          labelStyle: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textDark,
          ),
        );
      }).toList(),
    );
  }
}

class _CircularTimer extends StatelessWidget {
  final double progress;
  final String timeDisplay;
  final String label;
  final bool isBreak;

  const _CircularTimer({
    required this.progress,
    required this.timeDisplay,
    required this.label,
    required this.isBreak,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 260,
      child: CustomPaint(
        painter: _TimerPainter(
          progress: progress,
          color: isBreak ? AppColors.secondary : AppColors.primary,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                timeDisplay,
                style: const TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 2,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerPainter extends CustomPainter {
  final double progress;
  final Color color;

  _TimerPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;

    // Background circle
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerPainter old) =>
      old.progress != progress || old.color != color;
}

class _TimerControls extends StatelessWidget {
  final TimerStatus status;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onStop;

  const _TimerControls({
    required this.status,
    required this.onStart,
    required this.onPause,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (status == TimerStatus.running || status == TimerStatus.paused)
          _ControlButton(
            icon: Pixel.closebox,
            label: 'Stop',
            color: AppColors.accent,
            onTap: onStop,
          ),
        const SizedBox(width: 24),
        _ControlButton(
          icon: status == TimerStatus.running
              ? Pixel.pause
              : Pixel.play,
          label: status == TimerStatus.running ? 'Pause' : 'Start',
          color: AppColors.primary,
          onTap: status == TimerStatus.running ? onPause : onStart,
          large: true,
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool large;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = large ? 72.0 : 56.0;
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: AppColors.white, size: large ? 36 : 28),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(color: AppColors.textLight, fontSize: 12),
        ),
      ],
    );
  }
}
