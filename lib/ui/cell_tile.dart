import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'board_motion.dart';
import 'board_palette.dart';

/// Tek karenin çizimi. Hamle mantığı [MineBoard] içindedir.
class CellTile extends StatelessWidget {
  const CellTile({
    super.key,
    required this.row,
    required this.col,
    required this.palette,
    required this.openProgress,
    required this.pressed,
    required this.selected,
    required this.flagged,
    required this.satisfied,
    required this.inFog,
    required this.label,
    required this.mine,
    required this.hitMine,
    required this.busted,
    this.scouted = false,
    this.onScoutFinished,
    required this.onPointerDown,
    required this.onPointerMove,
    required this.onPointerUp,
    required this.onPointerCancel,
  });

  final int row;
  final int col;
  final BoardPalette palette;
  final double openProgress;
  final bool pressed;
  final bool selected;
  final bool flagged;
  final bool satisfied;
  final bool inFog;
  final String? label;
  final bool mine;
  final bool hitMine;
  final bool busted;
  final bool scouted;
  final VoidCallback? onScoutFinished;
  final PointerDownEventListener onPointerDown;
  final PointerMoveEventListener onPointerMove;
  final PointerUpEventListener onPointerUp;
  final PointerCancelEventListener onPointerCancel;

  @override
  Widget build(BuildContext context) {
    final progress = openProgress.clamp(0.0, 1.0);
    final tile = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: onPointerDown,
      onPointerMove: onPointerMove,
      onPointerUp: onPointerUp,
      onPointerCancel: onPointerCancel,
      child: SizedBox(
        width: BoardMotion.cellSize,
        height: BoardMotion.cellSize,
        child: _body(progress),
      ),
    );
    if (!scouted || !flagged) return tile;
    return _ScoutPulse(
      key: ValueKey('scout-glow-$row-$col'),
      onFinished: onScoutFinished ?? () {},
      child: tile,
    );
  }

  Widget _body(double progress) {
    // Ara geçiş yok: kapalı ya da açık — tek karede flip.
    if (progress < 1) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _SolidCover(color: palette.covered, sunk: pressed),
          if (flagged) Center(child: FlagDrop(key: ValueKey('flag-$row-$col'))),
          if (selected) const Positioned.fill(child: _SelectedRim()),
          if (inFog)
            Positioned.fill(
              child: FogVeil(
                key: ValueKey('fog-$row-$col'),
                color: palette.fog,
              ),
            ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        _Face(
          key: ValueKey('face-$row-$col'),
          row: row,
          col: col,
          palette: palette,
          label: label,
          mine: mine,
          hitMine: hitMine,
          busted: busted,
          satisfied: satisfied,
        ),
        if (selected) const Positioned.fill(child: _SelectedRim()),
        if (inFog)
          Positioned.fill(
            child: FogVeil(
              key: ValueKey('fog-$row-$col'),
              color: palette.fog,
            ),
          ),
      ],
    );
  }
}

class _ScoutPulse extends StatefulWidget {
  const _ScoutPulse({super.key, required this.child, required this.onFinished});

  final Widget child;
  final VoidCallback onFinished;

  @override
  State<_ScoutPulse> createState() => _ScoutPulseState();
}

class _ScoutPulseState extends State<_ScoutPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _pulse.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onFinished();
      });
    });
    _pulse.forward();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = math.sin(_pulse.value * math.pi * 2).abs();
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
            border: Border.all(
              color: Color.fromRGBO(226, 177, 90, 0.35 + 0.45 * t),
              width: 2,
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SolidCover extends StatelessWidget {
  const _SolidCover({required this.color, required this.sunk});

  final Color color;
  final bool sunk;

  @override
  Widget build(BuildContext context) {
    final base = sunk ? Color.lerp(color, Colors.black, 0.18)! : color;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
        border: Border.all(
          color: sunk ? const Color(0x44000000) : const Color(0x66FFFFFF),
          width: 1.2,
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    super.key,
    required this.row,
    required this.col,
    required this.palette,
    required this.label,
    required this.mine,
    required this.hitMine,
    required this.busted,
    required this.satisfied,
  });

  final int row;
  final int col;
  final BoardPalette palette;
  final String? label;
  final bool mine;
  final bool hitMine;
  final bool busted;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    if (!mine && !busted) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: Center(child: _content()),
      );
    }
    final ground = busted
        ? const Color(0xFF3A2A24)
        : (hitMine ? palette.mine : palette.mineSoft);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
        color: ground,
        border: Border.all(color: Colors.black.withValues(alpha: 0.18)),
      ),
      child: Center(child: _content()),
    );
  }

  Widget _content() {
    if (mine) {
      if (busted) {
        return CustomPaint(
          key: ValueKey('crater-$row-$col'),
          size: const Size(22, 22),
          painter: const _CraterPainter(),
        );
      }
      return CustomPaint(
        size: const Size(18, 18),
        painter: _MinePainter(color: palette.ink),
      );
    }
    if (label == null || label!.isEmpty) return const SizedBox.shrink();
    final hidden = label == '?';
    final value = int.tryParse(label!);
    final color = hidden ? palette.muted : palette.numberColor(value ?? 0);
    return Opacity(
      key: ValueKey('digit-$row-$col'),
      opacity: satisfied ? BoardMotion.satisfiedOpacity : 1,
      child: Text(
        label!,
        style: TextStyle(
          color: color,
          fontSize: hidden ? 18 : 22,
          fontWeight: FontWeight.w900,
          height: 1,
          letterSpacing: -0.8,
        ),
      ),
    );
  }
}

class _SelectedRim extends StatelessWidget {
  const _SelectedRim();

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
          border: Border.all(color: palette.ring, width: 2.4),
        ),
      ),
    );
  }
}

class FogVeil extends StatelessWidget {
  const FogVeil({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
        ),
      ),
    );
  }
}

class FlagDrop extends StatelessWidget {
  const FlagDrop({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return CustomPaint(
      size: const Size(16, 18),
      painter: _FlagPainter(cloth: palette.flag, pole: palette.pole),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter({required this.cloth, required this.pole});

  final Color cloth;
  final Color pole;

  @override
  void paint(Canvas canvas, Size size) {
    final polePaint = Paint()
      ..color = pole
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.34, size.height * 0.12),
      Offset(size.width * 0.34, size.height * 0.9),
      polePaint,
    );
    final path = Path()
      ..moveTo(size.width * 0.34, size.height * 0.14)
      ..lineTo(size.width * 0.92, size.height * 0.32)
      ..lineTo(size.width * 0.34, size.height * 0.52)
      ..close();
    canvas.drawPath(path, Paint()..color = cloth);
  }

  @override
  bool shouldRepaint(covariant _FlagPainter oldDelegate) {
    return oldDelegate.cloth != cloth || oldDelegate.pole != pole;
  }
}

class _MinePainter extends CustomPainter {
  const _MinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(c, size.shortestSide * 0.28, paint);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * size.shortestSide * 0.18,
        c + Offset(math.cos(a), math.sin(a)) * size.shortestSide * 0.42,
        paint
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _CraterPainter extends CustomPainter {
  const _CraterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      c,
      size.shortestSide * 0.42,
      Paint()..color = const Color(0xFF2A1A14),
    );
    canvas.drawCircle(
      c,
      size.shortestSide * 0.22,
      Paint()..color = const Color(0xFF15100C),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
