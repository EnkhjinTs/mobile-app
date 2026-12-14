import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common.dart';
import '../widgets/kino_logo.dart';

/// Апп нээгдэх дэлгэц: гэрэлтсэн лого, KinoGo нэр, ачаалж буй 3 цэг.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // Лого томорч, тодорч гарч ирнэ
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..forward();

  // Цэгүүд, долгион тасралтгүй хөдөлнө
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    final scale = Tween(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _intro, curve: Curves.easeOutBack));
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final logoSize = (shortest * 0.42).clamp(120.0, 220.0);

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // Голын нил ягаан гэрэл
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.75,
                  colors: [Color(0x553D2A7A), background],
                ),
              ),
            ),
          ),
          // Доод талын гэрэлтсэн долгион
          Positioned(
            left: 0,
            right: 0,
            bottom: 70,
            height: 200,
            child: AnimatedBuilder(
              animation: _loop,
              builder: (context, _) => CustomPaint(
                painter: _WavesPainter(phase: _loop.value * 2 * math.pi),
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: fade,
              child: ScaleTransition(
                scale: scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KinoLogoMark(size: logoSize),
                    const SizedBox(height: 28),
                    KinoWordmark(fontSize: logoSize * 0.34),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 56,
            child: AnimatedBuilder(
              animation: _loop,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++) _dot(i),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Цэгүүд ээлжлэн тодорно.
  Widget _dot(int i) {
    final t = (_loop.value * 3 - i) % 3;
    final active = (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0).toDouble();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      width: 9 + active * 3,
      height: 9 + active * 3,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(Colors.white24, accent, active),
        boxShadow: [
          if (active > 0.5)
            BoxShadow(color: accent.withValues(alpha: 0.6), blurRadius: 10),
        ],
      ),
    );
  }
}

class _WavesPainter extends CustomPainter {
  const _WavesPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 4; i++) {
      final path = Path();
      final amp = size.height * (0.16 + i * 0.05);
      for (var x = 0.0; x <= size.width; x += 4) {
        final t = x / size.width;
        final y = size.height * 0.5 +
            math.sin(t * math.pi * 2 + phase + i * 0.9) * amp * (0.4 + t * 0.6);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = accent.withValues(alpha: 0.08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = accent.withValues(alpha: 0.35 + i * 0.12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter oldDelegate) => oldDelegate.phase != phase;
}
