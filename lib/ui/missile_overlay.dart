import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board_motion.dart';
import 'play_settings.dart';

/// Gökyüzünden hedef kareye 350 ms inen füze ve çarpma patlaması.
class MissileStrikeOverlay extends StatefulWidget {
  const MissileStrikeOverlay({
    super.key,
    required this.boardKey,
    required this.row,
    required this.col,
    required this.onImpact,
    required this.onFinished,
  });

  final GlobalKey boardKey;
  final int row;
  final int col;
  final VoidCallback onImpact;
  final VoidCallback onFinished;

  static const flight = Duration(milliseconds: 350);
  static const shock = Duration(milliseconds: 520);

  @override
  State<MissileStrikeOverlay> createState() => _MissileStrikeOverlayState();
}

class _MissileStrikeOverlayState extends State<MissileStrikeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  var _hit = false;
  var _closed = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: MissileStrikeOverlay.flight + MissileStrikeOverlay.shock,
    )
      ..addListener(_watch)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _watch() {
    final elapsed = _clock.lastElapsedDuration;
    if (_hit || elapsed == null) return;
    if (elapsed < MissileStrikeOverlay.flight) return;
    _hit = true;
    if (PlaySettings.instance.vibration) {
      HapticFeedback.heavyImpact();
    }
    widget.onImpact();
  }

  void _finish() {
    if (_closed) return;
    _closed = true;
    if (!_hit) {
      _hit = true;
      widget.onImpact();
    }
    widget.onFinished();
  }

  Offset? _cellCenter(RenderBox overlay) {
    final target = widget.boardKey.currentContext?.findRenderObject();
    if (target is! RenderBox || !target.hasSize) return null;
    final origin = BoardMotion.cellOrigin(widget.row, widget.col);
    final local = origin +
        const Offset(BoardMotion.cellSize / 2, BoardMotion.cellSize / 2);
    return overlay.globalToLocal(target.localToGlobal(local));
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          key: const ValueKey('missile-overlay'),
          builder: (context, constraints) {
            return AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final overlay = context.findRenderObject();
                final fallback = Offset(
                  constraints.maxWidth / 2,
                  constraints.maxHeight * 0.42,
                );
                final impact = overlay is RenderBox && overlay.hasSize
                    ? _cellCenter(overlay) ?? fallback
                    : fallback;
                final launch = Offset(constraints.maxWidth * 0.18, -36);
                final flightEnd = MissileStrikeOverlay.flight.inMilliseconds /
                    _clock.duration!.inMilliseconds;
                final t = _clock.value;
                final flying = (t / flightEnd).clamp(0.0, 1.0);
                final shock = t <= flightEnd
                    ? 0.0
                    : ((t - flightEnd) / (1 - flightEnd)).clamp(0.0, 1.0);
                return CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: _StrikePainter(
                    launch: launch,
                    impact: impact,
                    flying: flying,
                    shock: shock,
                    flicker: math.sin(t * math.pi * 18),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StrikePainter extends CustomPainter {
  const _StrikePainter({
    required this.launch,
    required this.impact,
    required this.flying,
    required this.shock,
    required this.flicker,
  });

  final Offset launch;
  final Offset impact;
  final double flying;
  final double shock;
  final double flicker;

  Offset _arc(double t) {
    final bend = Offset(
      (launch.dx + impact.dx) / 2 + 36,
      math.min(launch.dy, impact.dy) - 28,
    );
    final u = 1 - t;
    return Offset(
      u * u * launch.dx + 2 * u * t * bend.dx + t * t * impact.dx,
      u * u * launch.dy + 2 * u * t * bend.dy + t * t * impact.dy,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (flying < 1) {
      final eased = Curves.easeIn.transform(flying);
      final head = _arc(eased);
      final ahead = _arc((eased + 0.04).clamp(0.0, 1.0));
      final angle = math.atan2(ahead.dy - head.dy, ahead.dx - head.dx);
      for (var i = 6; i >= 1; i--) {
        final sample = _arc((eased - i * 0.035).clamp(0.0, 1.0));
        final fade = (1 - i / 7) * 0.55;
        canvas.drawCircle(
          sample,
          2.2 + i * 1.15,
          Paint()..color = const Color(0xFF8A93A0).withValues(alpha: fade),
        );
      }
      _rocket(canvas, head, angle);
      return;
    }
    if (shock <= 0) return;
    final fade = 1 - shock;
    canvas.drawCircle(
      impact,
      10 + 28 * shock,
      Paint()..color = const Color(0xFFFFF6D4).withValues(alpha: fade * 0.85),
    );
    for (final ring in [1.0, 0.62]) {
      final local = ((shock - (1 - ring)) / ring).clamp(0.0, 1.0);
      if (local <= 0) continue;
      canvas.drawCircle(
        impact,
        12 + 78 * local,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - local) + 1
          ..color = const Color(0xFFFF8A1E).withValues(alpha: 1 - local),
      );
    }
    for (var i = 0; i < 10; i++) {
      final theta = i / 10 * math.pi * 2 + 0.2;
      final dist = 8 + 46 * shock;
      final spark = impact +
          Offset(
            math.cos(theta) * dist,
            math.sin(theta) * dist + 18 * shock * shock,
          );
      canvas.drawCircle(
        spark,
        2.4 * fade + 0.6,
        Paint()
          ..color =
              (i.isEven ? const Color(0xFFFFE7A0) : const Color(0xFFE25B2A))
                  .withValues(alpha: fade),
      );
    }
  }

  void _rocket(Canvas canvas, Offset head, double angle) {
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(angle);
    final flame = 7 + 5 * flicker.abs();
    canvas.drawPath(
      Path()
        ..moveTo(-7, 3.2)
        ..quadraticBezierTo(-8 - flame, 0, -7, -3.2)
        ..close(),
      Paint()..color = const Color(0xFFFF8A1E),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-5, 1.6)
        ..quadraticBezierTo(-6 - flame * 0.55, 0, -5, -1.6)
        ..close(),
      Paint()..color = const Color(0xFFFFF6D4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8, -3.4, 16, 6.8),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFE7EEF6),
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, -3.4)
        ..lineTo(17, 0)
        ..lineTo(8, 3.4)
        ..close(),
      Paint()..color = const Color(0xFFE25B2A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-7, 3)
        ..lineTo(-1, 3)
        ..lineTo(-8, 7.5)
        ..close(),
      Paint()..color = const Color(0xFF5A2E10),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-7, -3)
        ..lineTo(-1, -3)
        ..lineTo(-8, -7.5)
        ..close(),
      Paint()..color = const Color(0xFF5A2E10),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StrikePainter oldDelegate) {
    return oldDelegate.flying != flying ||
        oldDelegate.shock != shock ||
        oldDelegate.flicker != flicker ||
        oldDelegate.impact != impact ||
        oldDelegate.launch != launch;
  }
}
