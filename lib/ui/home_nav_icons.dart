import 'dart:math' as math;

import 'package:flutter/material.dart';

enum HomeNavIcon { shop, duel, home, chapters, settings }

class HomeNavGlyph extends StatelessWidget {
  const HomeNavGlyph(this.icon, {super.key, required this.active, this.size = 34});

  final HomeNavIcon icon;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _NavPainter(icon, active: active),
    );
  }
}

class _NavPainter extends CustomPainter {
  const _NavPainter(this.icon, {required this.active});

  final HomeNavIcon icon;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    switch (icon) {
      case HomeNavIcon.shop:
        _shop(canvas, size);
      case HomeNavIcon.duel:
        _swords(canvas, size);
      case HomeNavIcon.home:
        _house(canvas, size);
      case HomeNavIcon.chapters:
        _map(canvas, size);
      case HomeNavIcon.settings:
        _gear(canvas, size);
    }
  }

  void _shop(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.18, s * 0.42, s * 0.64, s * 0.42),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(
      body.shift(Offset(0, s * 0.04)),
      Paint()..color = const Color(0xFF6B3A10),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFFFF0D0));
    final awning = Path()
      ..moveTo(s * 0.12, s * 0.42)
      ..lineTo(s * 0.88, s * 0.42)
      ..lineTo(s * 0.80, s * 0.22)
      ..lineTo(s * 0.20, s * 0.22)
      ..close();
    canvas.drawPath(awning, Paint()..color = const Color(0xFFE53935));
    for (var i = 0; i < 4; i++) {
      final x0 = s * (0.22 + i * 0.15);
      canvas.drawRect(
        Rect.fromLTWH(x0, s * 0.22, s * 0.075, s * 0.20),
        Paint()..color = Colors.white,
      );
    }
    canvas.drawCircle(Offset(s * 0.38, s * 0.62), s * 0.08, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(Offset(s * 0.58, s * 0.68), s * 0.07, Paint()..color = const Color(0xFFFFC107));
  }

  void _swords(Canvas canvas, Size size) {
    final s = size.shortestSide;
    void blade(double rot) {
      canvas.save();
      canvas.translate(s / 2, s / 2);
      canvas.rotate(rot);
      final guard = Paint()..color = const Color(0xFFE2B15A);
      final steel = Paint()..color = const Color(0xFFE8EEF5);
      final edge = Paint()
        ..color = const Color(0xFF9AA7B5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.03;
      final bladeRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.08), width: s * 0.14, height: s * 0.62),
        Radius.circular(s * 0.05),
      );
      canvas.drawRRect(bladeRect, steel);
      canvas.drawRRect(bladeRect, edge);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s * 0.18), width: s * 0.34, height: s * 0.10),
          Radius.circular(s * 0.04),
        ),
        guard,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s * 0.30), width: s * 0.10, height: s * 0.18),
          Radius.circular(s * 0.03),
        ),
        Paint()..color = const Color(0xFF8D6E63),
      );
      canvas.restore();
    }

    blade(-0.55);
    blade(0.55);
  }

  void _house(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final wall = Path()
      ..moveTo(s * 0.22, s * 0.48)
      ..lineTo(s * 0.78, s * 0.48)
      ..lineTo(s * 0.78, s * 0.82)
      ..lineTo(s * 0.22, s * 0.82)
      ..close();
    canvas.drawPath(wall.shift(Offset(0, s * 0.03)), Paint()..color = const Color(0xFF5D4037));
    canvas.drawPath(wall, Paint()..color = const Color(0xFFFFF3E0));
    final roof = Path()
      ..moveTo(s * 0.14, s * 0.50)
      ..lineTo(s * 0.50, s * 0.18)
      ..lineTo(s * 0.86, s * 0.50)
      ..close();
    canvas.drawPath(roof.shift(Offset(0, s * 0.03)), Paint()..color = const Color(0xFF8B1E1E));
    canvas.drawPath(roof, Paint()..color = const Color(0xFFE53935));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.42, s * 0.58, s * 0.16, s * 0.24),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = const Color(0xFF5D4037),
    );
    canvas.drawCircle(Offset(s * 0.34, s * 0.62), s * 0.05, Paint()..color = const Color(0xFF81D4FA));
    canvas.drawCircle(Offset(s * 0.66, s * 0.62), s * 0.05, Paint()..color = const Color(0xFF81D4FA));
  }

  void _map(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final sheet = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.18, s * 0.20, s * 0.64, s * 0.58),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(sheet.shift(Offset(0, s * 0.04)), Paint()..color = const Color(0xFF6D4C1D));
    canvas.drawRRect(sheet, Paint()..color = const Color(0xFFFFE0A3));
    final route = Paint()
      ..color = const Color(0xFF8D6E63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(s * 0.32, s * 0.62)
      ..quadraticBezierTo(s * 0.42, s * 0.34, s * 0.68, s * 0.48);
    canvas.drawPath(path, route);
    canvas.drawCircle(Offset(s * 0.68, s * 0.34), s * 0.10, Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(Offset(s * 0.68, s * 0.34), s * 0.04, Paint()..color = Colors.white);
  }

  void _gear(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    final tooth = Paint()..color = const Color(0xFFCFD8DC);
    final core = Paint()..color = const Color(0xFF90A4AE);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    for (var i = 0; i < 8; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, -s * 0.30), width: s * 0.16, height: s * 0.22),
          Radius.circular(s * 0.04),
        ),
        tooth,
      );
      canvas.rotate(math.pi / 4);
    }
    canvas.restore();
    canvas.drawCircle(c, s * 0.24, tooth);
    canvas.drawCircle(c, s * 0.22, core);
    canvas.drawCircle(c, s * 0.09, Paint()..color = const Color(0xFF263238));
  }

  @override
  bool shouldRepaint(covariant _NavPainter oldDelegate) {
    return oldDelegate.icon != icon || oldDelegate.active != active;
  }
}
