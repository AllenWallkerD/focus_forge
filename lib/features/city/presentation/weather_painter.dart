import 'dart:math';
import 'package:flutter/material.dart';
import '../domain/weather_state.dart';

class WeatherOverlayPainter extends CustomPainter {
  final WeatherType weatherType;
  final double animation; // 0.0 – 1.0

  // Fixed particle pool — pre-allocated, recycled.
  static const int _maxParticles = 120;
  static final List<_Particle> _particles = List.generate(
    _maxParticles,
    (i) => _Particle(
      x: Random(i).nextDouble(),
      y: Random(i * 7).nextDouble(),
      speed: 0.3 + Random(i * 13).nextDouble() * 0.7,
      size: 1.0 + Random(i * 31).nextDouble() * 2.0,
    ),
  );

  WeatherOverlayPainter({
    required this.weatherType,
    required this.animation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (weatherType) {
      case WeatherType.clear:
        return;
      case WeatherType.rain:
        _paintRain(canvas, size);
        break;
      case WeatherType.snow:
        _paintSnow(canvas, size);
        break;
      case WeatherType.cloudy:
        _paintClouds(canvas, size);
        break;
    }
  }

  void _paintRain(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4FC3F7).withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final p in _particles) {
      final x = p.x * size.width + animation * 30;
      final baseY = ((p.y + animation * p.speed * 2) % 1.2) * size.height;

      // Diagonal rain line
      canvas.drawLine(
        Offset(x, baseY),
        Offset(x - 4, baseY + 10 * p.size),
        paint,
      );
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6);

    for (final p in _particles) {
      final drift = sin(animation * 2 * pi + p.x * 10) * 15;
      final x = p.x * size.width + drift;
      final baseY = ((p.y + animation * p.speed * 0.5) % 1.1) * size.height;

      canvas.drawCircle(
        Offset(x, baseY),
        p.size * 0.8,
        paint,
      );
    }
  }

  void _paintClouds(Canvas canvas, Size size) {
    // Draw a few semi-transparent cloud ellipses
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12);

    for (int i = 0; i < 5; i++) {
      final p = _particles[i * 20];
      final x = (p.x * size.width + animation * 50 * p.speed) %
          (size.width + 200) -
          100;
      final y = p.y * size.height * 0.3 + 20;

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 120 + p.size * 30,
          height: 40 + p.size * 10,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WeatherOverlayPainter old) =>
      old.weatherType != weatherType || old.animation != animation;
}

class _Particle {
  final double x;
  final double y;
  final double speed;
  final double size;

  const _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
  });
}
