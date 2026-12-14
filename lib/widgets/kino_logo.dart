import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common.dart';

/// KinoGo лого: киноны хальс шиг нүхтэй, гэрэлтсэн ▶ дүрс.
class KinoLogoMark extends StatelessWidget {
  const KinoLogoMark({super.key, this.size = 120, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LogoPainter(glow: glow)),
    );
  }
}

/// "Kino" + нил ягаан "Go".
class KinoWordmark extends StatelessWidget {
  const KinoWordmark({
    super.key,
    this.fontSize = 40,
    this.color = Colors.white,
    this.goColor = accent,
  });

  final double fontSize;
  final Color color;
  final Color goColor;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Kino', style: TextStyle(color: color)),
          TextSpan(text: 'Go', style: TextStyle(color: goColor)),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1,
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.glow});

  final bool glow;

  /// Булангууд нь бөөрөнхий гурвалжин.
  static Path roundedTriangle(List<Offset> pts, double r) {
    final path = Path();
    for (var i = 0; i < 3; i++) {
      final p0 = pts[(i + 2) % 3];
      final p1 = pts[i];
      final p2 = pts[(i + 1) % 3];
      final a = p1 + (p0 - p1) / (p0 - p1).distance * r;
      final b = p1 + (p2 - p1) / (p2 - p1).distance * r;
      if (i == 0) {
        path.moveTo(a.dx, a.dy);
      } else {
        path.lineTo(a.dx, a.dy);
      }
      path.quadraticBezierTo(p1.dx, p1.dy, b.dx, b.dy);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final top = Offset(s * 0.22, s * 0.12);
    final right = Offset(s * 0.92, s * 0.50);
    final bottom = Offset(s * 0.22, s * 0.88);
    final path = roundedTriangle([top, right, bottom], s * 0.12);
    final stroke = s * 0.11;

    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 1.6
          ..color = accent.withValues(alpha: 0.7)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.055),
      );
    }

    // Хальсны тууз
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1EAFF), Color(0xFFC0A8FF), Color(0xFF8B6CF0)],
          stops: [0, 0.5, 1],
        ).createShader(Offset.zero & size),
    );

    // Хальсны нүхнүүд дээд ирмэгийн дагуу
    final dir = right - top;
    final angle = math.atan2(dir.dy, dir.dx);
    final hole = Paint()..color = const Color(0xE610101C);
    for (var i = 0; i < 5; i++) {
      final t = 0.22 + i * 0.08;
      final c = top + dir * t;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s * 0.034, height: s * 0.046),
          Radius.circular(s * 0.008),
        ),
        hole,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) => oldDelegate.glow != glow;
}
