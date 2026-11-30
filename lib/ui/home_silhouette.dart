import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Şehir kartının yarı saydam silüeti. Varlık dosyası gerekmez.
class CitySilhouette extends StatelessWidget {
  const CitySilhouette({
    super.key,
    required this.cityName,
    required this.color,
  });

  final String cityName;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: cityName == 'Kapadokya'
          ? _ChimneyPainter(color)
          : _SkylinePainter(color),
    );
  }
}

class _SkylinePainter extends CustomPainter {
  const _SkylinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = color.withValues(alpha: 0.28);
    final w = size.width;
    final h = size.height;
    final ground = h * 0.78;

    canvas.drawRect(Rect.fromLTWH(0, ground, w, h - ground), ink);

    void tower(double x, double width, double top) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, width, ground - top),
          const Radius.circular(3),
        ),
        ink,
      );
    }

    tower(w * 0.58, w * 0.07, h * 0.18);
    final cone = Path()
      ..moveTo(w * 0.55, h * 0.2)
      ..lineTo(w * 0.615, h * 0.02)
      ..lineTo(w * 0.68, h * 0.2)
      ..close();
    canvas.drawPath(cone, ink);

    tower(w * 0.18, w * 0.035, h * 0.28);
    tower(w * 0.4, w * 0.035, h * 0.34);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.3, h * 0.58),
        width: w * 0.22,
        height: h * 0.28,
      ),
      math.pi,
      math.pi,
      true,
      ink,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.82, h * 0.62),
        width: w * 0.16,
        height: h * 0.2,
      ),
      math.pi,
      math.pi,
      true,
      ink,
    );
  }

  @override
  bool shouldRepaint(covariant _SkylinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _ChimneyPainter extends CustomPainter {
  const _ChimneyPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = color.withValues(alpha: 0.3);
    final w = size.width;
    final h = size.height;

    void chimney(double center, double width, double top, double cap) {
      final path = Path()
        ..moveTo(center - width * 0.55, h * 0.86)
        ..lineTo(center - width * 0.28, top)
        ..lineTo(center + width * 0.28, top)
        ..lineTo(center + width * 0.55, h * 0.86)
        ..close();
      canvas.drawPath(path, ink);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center, top),
          width: width,
          height: cap,
        ),
        ink,
      );
    }

    chimney(w * 0.28, w * 0.22, h * 0.42, h * 0.12);
    chimney(w * 0.58, w * 0.28, h * 0.18, h * 0.14);
    chimney(w * 0.84, w * 0.16, h * 0.5, h * 0.1);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.84, w, h * 0.16), ink);
  }

  @override
  bool shouldRepaint(covariant _ChimneyPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
