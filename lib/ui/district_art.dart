import 'dart:math' as math;

import 'package:flutter/material.dart';

/// İlçenin küçük simgesi. Harita düğmesinin içine oturur.
class DistrictMark extends StatelessWidget {
  const DistrictMark({
    super.key,
    required this.district,
    required this.color,
  });

  final String district;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MarkPainter(district: district, color: color),
      child: const SizedBox.expand(),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.district, required this.color});

  final String district;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final unit = size.shortestSide;
    final ox = (size.width - unit) / 2;
    final oy = (size.height - unit) / 2;
    canvas.save();
    canvas.translate(ox, oy);
    _draw(canvas, unit, ink, line);
    canvas.restore();
  }

  void _draw(Canvas canvas, double s, Paint ink, Paint line) {
    switch (district) {
      case 'Kadıköy':
        _ferry(canvas, s, ink, line);
      case 'Moda':
        _sunPier(canvas, s, ink, line);
      case 'Beşiktaş':
        _arch(canvas, s, ink);
      case 'Karaköy':
        _wharf(canvas, s, ink);
      case 'Galata':
        _tower(canvas, s, ink);
      case 'Üsküdar':
        _maiden(canvas, s, ink, line);
      case 'Ortaköy':
        _mosque(canvas, s, ink);
      case 'Eminönü':
        _bazaar(canvas, s, ink, line);
      case 'Balat':
        _stairs(canvas, s, ink);
      case 'Boğaz':
        _bridge(canvas, s, ink, line);
      case 'Ürgüp':
        _stoneHouses(canvas, s, ink);
      case 'Göreme':
        _valley(canvas, s, ink);
      case 'Avanos':
        _pot(canvas, s, ink, line);
      case 'Ortahisar':
        _citadel(canvas, s, ink);
      case 'Uçhisar':
        _peak(canvas, s, ink);
      case 'Çavuşin':
        _village(canvas, s, ink);
      case 'Mustafapaşa':
        _windowHouse(canvas, s, ink);
      case 'Ihlara':
        _canyon(canvas, s, ink);
      case 'Derinkuyu':
        _shaft(canvas, s, ink);
      case 'Paşabağ':
        _chimneys(canvas, s, ink);
      default:
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.16, ink);
    }
  }

  void _ferry(Canvas canvas, double s, Paint ink, Paint line) {
    final hull = Path()
      ..moveTo(s * 0.16, s * 0.58)
      ..lineTo(s * 0.84, s * 0.58)
      ..quadraticBezierTo(s * 0.78, s * 0.78, s * 0.5, s * 0.78)
      ..quadraticBezierTo(s * 0.22, s * 0.78, s * 0.16, s * 0.58)
      ..close();
    canvas.drawPath(hull, ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.34, s * 0.38, s * 0.32, s * 0.2),
        Radius.circular(s * 0.04),
      ),
      ink,
    );
    canvas.drawLine(
        Offset(s * 0.18, s * 0.86), Offset(s * 0.82, s * 0.86), line);
  }

  void _sunPier(Canvas canvas, double s, Paint ink, Paint line) {
    canvas.drawCircle(Offset(s * 0.68, s * 0.3), s * 0.12, ink);
    canvas.drawLine(
        Offset(s * 0.22, s * 0.72), Offset(s * 0.78, s * 0.72), line);
    canvas.drawLine(Offset(s * 0.5, s * 0.72), Offset(s * 0.5, s * 0.5), line);
  }

  void _arch(Canvas canvas, double s, Paint ink) {
    final path = Path()
      ..moveTo(s * 0.2, s * 0.78)
      ..lineTo(s * 0.2, s * 0.46)
      ..arcToPoint(
        Offset(s * 0.8, s * 0.46),
        radius: Radius.circular(s * 0.3),
        clockwise: true,
      )
      ..lineTo(s * 0.8, s * 0.78)
      ..close();
    canvas.drawPath(path, ink);
  }

  void _wharf(Canvas canvas, double s, Paint ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.18, s * 0.46, s * 0.22, s * 0.28),
        Radius.circular(s * 0.03),
      ),
      ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.44, s * 0.34, s * 0.18, s * 0.4),
        Radius.circular(s * 0.03),
      ),
      ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.66, s * 0.5, s * 0.16, s * 0.24),
        Radius.circular(s * 0.03),
      ),
      ink,
    );
  }

  void _tower(Canvas canvas, double s, Paint ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.4, s * 0.34, s * 0.2, s * 0.44),
        Radius.circular(s * 0.04),
      ),
      ink,
    );
    final cone = Path()
      ..moveTo(s * 0.34, s * 0.36)
      ..lineTo(s * 0.5, s * 0.14)
      ..lineTo(s * 0.66, s * 0.36)
      ..close();
    canvas.drawPath(cone, ink);
    canvas.drawCircle(Offset(s * 0.5, s * 0.84), s * 0.05, ink);
  }

  void _maiden(Canvas canvas, double s, Paint ink, Paint line) {
    canvas.drawLine(
        Offset(s * 0.16, s * 0.74), Offset(s * 0.84, s * 0.74), line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.4, s * 0.4, s * 0.2, s * 0.28),
        Radius.circular(s * 0.08),
      ),
      ink,
    );
    final roof = Path()
      ..moveTo(s * 0.36, s * 0.42)
      ..lineTo(s * 0.5, s * 0.24)
      ..lineTo(s * 0.64, s * 0.42)
      ..close();
    canvas.drawPath(roof, ink);
  }

  void _mosque(Canvas canvas, double s, Paint ink) {
    canvas.drawCircle(Offset(s * 0.46, s * 0.48), s * 0.16, ink);
    canvas.drawRect(Rect.fromLTWH(s * 0.3, s * 0.52, s * 0.34, s * 0.24), ink);
    canvas.drawRect(
        Rect.fromLTWH(s * 0.68, s * 0.28, s * 0.045, s * 0.48), ink);
    canvas.drawCircle(Offset(s * 0.702, s * 0.26), s * 0.04, ink);
  }

  void _bazaar(Canvas canvas, double s, Paint ink, Paint line) {
    for (var i = 0; i < 3; i++) {
      final left = s * (0.18 + i * 0.22);
      canvas.drawArc(
        Rect.fromLTWH(left, s * 0.4, s * 0.18, s * 0.28),
        math.pi,
        math.pi,
        true,
        ink,
      );
    }
    canvas.drawLine(
        Offset(s * 0.16, s * 0.72), Offset(s * 0.84, s * 0.72), line);
  }

  void _stairs(Canvas canvas, double s, Paint ink) {
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            s * (0.22 + i * 0.04),
            s * (0.28 + i * 0.12),
            s * (0.56 - i * 0.08),
            s * 0.08,
          ),
          Radius.circular(s * 0.02),
        ),
        ink,
      );
    }
  }

  void _bridge(Canvas canvas, double s, Paint ink, Paint line) {
    canvas.drawRect(Rect.fromLTWH(s * 0.16, s * 0.42, s * 0.06, s * 0.32), ink);
    canvas.drawRect(Rect.fromLTWH(s * 0.78, s * 0.42, s * 0.06, s * 0.32), ink);
    canvas.drawLine(
        Offset(s * 0.22, s * 0.48), Offset(s * 0.78, s * 0.48), line);
    canvas.drawLine(
        Offset(s * 0.5, s * 0.28), Offset(s * 0.22, s * 0.48), line);
    canvas.drawLine(
        Offset(s * 0.5, s * 0.28), Offset(s * 0.78, s * 0.48), line);
  }

  void _stoneHouses(Canvas canvas, double s, Paint ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.18, s * 0.48, s * 0.28, s * 0.26),
        Radius.circular(s * 0.08),
      ),
      ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.5, s * 0.36, s * 0.3, s * 0.38),
        Radius.circular(s * 0.1),
      ),
      ink,
    );
  }

  void _valley(Canvas canvas, double s, Paint ink) {
    final left = Path()
      ..moveTo(s * 0.08, s * 0.8)
      ..lineTo(s * 0.28, s * 0.28)
      ..lineTo(s * 0.42, s * 0.8)
      ..close();
    final right = Path()
      ..moveTo(s * 0.48, s * 0.8)
      ..lineTo(s * 0.7, s * 0.22)
      ..lineTo(s * 0.9, s * 0.8)
      ..close();
    canvas.drawPath(left, ink);
    canvas.drawPath(right, ink);
  }

  void _pot(Canvas canvas, double s, Paint ink, Paint line) {
    canvas.drawLine(
        Offset(s * 0.16, s * 0.78), Offset(s * 0.84, s * 0.78), line);
    final pot = Path()
      ..moveTo(s * 0.36, s * 0.42)
      ..quadraticBezierTo(s * 0.3, s * 0.7, s * 0.5, s * 0.7)
      ..quadraticBezierTo(s * 0.7, s * 0.7, s * 0.64, s * 0.42)
      ..close();
    canvas.drawPath(pot, ink);
  }

  void _citadel(Canvas canvas, double s, Paint ink) {
    final rock = Path()
      ..moveTo(s * 0.18, s * 0.8)
      ..lineTo(s * 0.32, s * 0.46)
      ..lineTo(s * 0.46, s * 0.28)
      ..lineTo(s * 0.62, s * 0.4)
      ..lineTo(s * 0.78, s * 0.8)
      ..close();
    canvas.drawPath(rock, ink);
  }

  void _peak(Canvas canvas, double s, Paint ink) {
    final peak = Path()
      ..moveTo(s * 0.14, s * 0.8)
      ..lineTo(s * 0.5, s * 0.16)
      ..lineTo(s * 0.86, s * 0.8)
      ..close();
    canvas.drawPath(peak, ink);
  }

  void _village(Canvas canvas, double s, Paint ink) {
    for (var i = 0; i < 3; i++) {
      final left = s * (0.16 + i * 0.24);
      canvas.drawRect(Rect.fromLTWH(left, s * 0.5, s * 0.18, s * 0.24), ink);
      final roof = Path()
        ..moveTo(left - s * 0.02, s * 0.52)
        ..lineTo(left + s * 0.09, s * 0.36)
        ..lineTo(left + s * 0.2, s * 0.52)
        ..close();
      canvas.drawPath(roof, ink);
    }
  }

  void _windowHouse(Canvas canvas, double s, Paint ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.28, s * 0.36, s * 0.44, s * 0.4),
        Radius.circular(s * 0.04),
      ),
      ink,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.54),
        width: s * 0.12,
        height: s * 0.14,
      ),
      Paint()..color = const Color(0xFF172029),
    );
  }

  void _canyon(Canvas canvas, double s, Paint ink) {
    canvas.drawPath(
      Path()
        ..moveTo(0, s * 0.2)
        ..lineTo(s * 0.34, s * 0.2)
        ..lineTo(s * 0.22, s * 0.86)
        ..lineTo(0, s * 0.86)
        ..close(),
      ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s, s * 0.2)
        ..lineTo(s * 0.66, s * 0.2)
        ..lineTo(s * 0.78, s * 0.86)
        ..lineTo(s, s * 0.86)
        ..close(),
      ink,
    );
  }

  void _shaft(Canvas canvas, double s, Paint ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.34, s * 0.18, s * 0.32, s * 0.64),
        Radius.circular(s * 0.06),
      ),
      ink,
    );
    final step = Paint()..color = const Color(0xFF172029);
    for (var i = 0; i < 3; i++) {
      final y = s * (0.32 + i * 0.16);
      canvas.drawLine(
        Offset(s * 0.4, y),
        Offset(s * 0.6, y),
        step
          ..strokeWidth = s * 0.035
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _chimneys(Canvas canvas, double s, Paint ink) {
    void cone(double x, double h) {
      canvas.drawPath(
        Path()
          ..moveTo(x - s * 0.1, s * 0.8)
          ..lineTo(x, h)
          ..lineTo(x + s * 0.1, s * 0.8)
          ..close(),
        ink,
      );
      canvas.drawCircle(Offset(x, h - s * 0.02), s * 0.045, ink);
    }

    cone(s * 0.32, s * 0.42);
    cone(s * 0.52, s * 0.24);
    cone(s * 0.72, s * 0.48);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) {
    return oldDelegate.district != district || oldDelegate.color != color;
  }
}
