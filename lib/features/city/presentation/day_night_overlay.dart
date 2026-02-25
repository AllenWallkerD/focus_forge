import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/day_night_state.dart';

class DayNightOverlay extends ConsumerWidget {
  const DayNightOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dayNight = ref.watch(dayNightProvider);

    if (dayNight.tintOpacity <= 0) return const SizedBox.shrink();

    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _DayNightPainter(
            tintColor: dayNight.tintColor,
            tintOpacity: dayNight.tintOpacity,
            showStars: dayNight.showStars,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _DayNightPainter extends CustomPainter {
  final Color tintColor;
  final double tintOpacity;
  final bool showStars;

  // Pre-generated star positions
  static final List<Offset> _starPositions = List.generate(
    40,
    (i) => Offset(
      Random(i * 17).nextDouble(),
      Random(i * 31).nextDouble() * 0.4,
    ),
  );

  _DayNightPainter({
    required this.tintColor,
    required this.tintOpacity,
    required this.showStars,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Tint overlay
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = tintColor.withValues(alpha: tintOpacity),
    );

    // Star dots at night
    if (showStars) {
      final starPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.6);

      for (final pos in _starPositions) {
        canvas.drawCircle(
          Offset(pos.dx * size.width, pos.dy * size.height),
          1.0,
          starPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DayNightPainter old) =>
      old.tintColor != tintColor ||
      old.tintOpacity != tintOpacity ||
      old.showStars != showStars;
}
