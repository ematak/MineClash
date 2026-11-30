import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

/// Her 5. bölümün harita ikonu.
enum LevelBadge { hourglass, fog, skull, crown, question }

LevelBadge? badgeForLevel(LevelConfig config) {
  if (!config.isBossLevel) return null;
  return switch (config.bossMechanic) {
    BossMechanic.timeAttack => LevelBadge.hourglass,
    BossMechanic.fogOfWar => LevelBadge.fog,
    BossMechanic.shiftingMines => LevelBadge.skull,
    BossMechanic.hiddenNumbers => LevelBadge.question,
    BossMechanic.customShape => LevelBadge.crown,
    BossMechanic.none => null,
  };
}

class LevelBadgeIcon extends StatelessWidget {
  const LevelBadgeIcon({
    super.key,
    required this.badge,
    required this.color,
    this.size = 28,
  });

  final LevelBadge badge;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BadgePainter(badge: badge, color: color),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter({required this.badge, required this.color});

  final LevelBadge badge;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    switch (badge) {
      case LevelBadge.hourglass:
        _hourglass(canvas, size, paint, fill);
      case LevelBadge.fog:
        _fog(canvas, size, paint);
      case LevelBadge.skull:
        _skull(canvas, size, paint, fill);
      case LevelBadge.crown:
        _crown(canvas, size, paint, fill);
      case LevelBadge.question:
        _question(canvas, size, fill);
    }
  }

  void _hourglass(Canvas canvas, Size size, Paint paint, Paint fill) {
    final top = Path()
      ..moveTo(size.width * 0.22, size.height * 0.18)
      ..lineTo(size.width * 0.78, size.height * 0.18)
      ..lineTo(size.width * 0.5, size.height * 0.5)
      ..close();
    final bottom = Path()
      ..moveTo(size.width * 0.22, size.height * 0.82)
      ..lineTo(size.width * 0.78, size.height * 0.82)
      ..lineTo(size.width * 0.5, size.height * 0.5)
      ..close();
    canvas.drawPath(top, paint);
    canvas.drawPath(bottom, fill);
  }

  void _fog(Canvas canvas, Size size, Paint paint) {
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.32 + i * 0.18);
      final inset = size.width * (0.08 + i * 0.08);
      canvas.drawLine(
        Offset(inset, y),
        Offset(size.width - inset, y),
        paint,
      );
    }
  }

  void _skull(Canvas canvas, Size size, Paint paint, Paint fill) {
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.4),
      size.width * 0.24,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.42, size.height * 0.38),
      1.6,
      fill,
    );
    canvas.drawCircle(
      Offset(size.width * 0.58, size.height * 0.38),
      1.6,
      fill,
    );
    canvas.drawLine(
      Offset(size.width * 0.38, size.height * 0.72),
      Offset(size.width * 0.62, size.height * 0.72),
      paint,
    );
  }

  void _crown(Canvas canvas, Size size, Paint paint, Paint fill) {
    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.68)
      ..lineTo(size.width * 0.16, size.height * 0.38)
      ..lineTo(size.width * 0.34, size.height * 0.52)
      ..lineTo(size.width * 0.5, size.height * 0.24)
      ..lineTo(size.width * 0.66, size.height * 0.52)
      ..lineTo(size.width * 0.84, size.height * 0.38)
      ..lineTo(size.width * 0.84, size.height * 0.68)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.24),
      1.7,
      fill,
    );
  }

  void _question(Canvas canvas, Size size, Paint fill) {
    final text = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          color: color,
          fontSize: size.width * 0.72,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      Offset(
        (size.width - text.width) / 2,
        (size.height - text.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _BadgePainter oldDelegate) {
    return oldDelegate.badge != badge || oldDelegate.color != color;
  }
}
