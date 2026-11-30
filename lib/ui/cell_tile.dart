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
    final curved = Curves.easeOutCubic.transform(openProgress.clamp(0, 1));
    final revealScale = BoardMotion.revealStartScale +
        (1 - BoardMotion.revealStartScale) * curved;

    final tile = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: onPointerDown,
      onPointerMove: onPointerMove,
      onPointerUp: onPointerUp,
      onPointerCancel: onPointerCancel,
      child: Transform.translate(
        offset: pressed ? const Offset(0, 2) : Offset.zero,
        child: Transform.scale(
          scale: pressed ? BoardMotion.pressScale : 1,
          child: SizedBox(
            width: BoardMotion.cellSize,
            height: BoardMotion.cellSize,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (openProgress < 1)
                  Positioned.fill(
                    child: _Cover(
                      palette: palette,
                      opacity: 1 - curved,
                      sunk: pressed,
                    ),
                  ),
                if (openProgress > 0)
                  Positioned.fill(
                    child: Opacity(
                      key: ValueKey('face-$row-$col'),
                      opacity: curved,
                      child: Transform.scale(
                        scale: revealScale,
                        child: _Face(
                          row: row,
                          col: col,
                          palette: palette,
                          label: label,
                          mine: mine,
                          hitMine: hitMine,
                          busted: busted,
                          satisfied: satisfied,
                        ),
                      ),
                    ),
                  ),
                if (flagged && openProgress == 0)
                  Center(child: FlagDrop(key: ValueKey('flag-$row-$col'))),
                if (selected) const Positioned.fill(child: _SelectedRim()),
                if (inFog)
                  Positioned.fill(
                    child: FogVeil(
                      key: ValueKey('fog-$row-$col'),
                      color: palette.fog,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!scouted || !flagged) return tile;
    return _ScoutPulse(
      key: ValueKey('scout-glow-$row-$col'),
      onFinished: onScoutFinished ?? () {},
      child: tile,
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
    duration: const Duration(milliseconds: 1600),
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
        final t = math.sin(_pulse.value * math.pi * 4).abs();
        return Transform.scale(
          scale: 1 + 0.08 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(BoardMotion.cellRadius),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE2B15A)
                      .withValues(alpha: 0.25 + 0.55 * t),
                  blurRadius: 6 + 10 * t,
                  spreadRadius: 0.5 + t,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.palette,
    required this.opacity,
    required this.sunk,
  });

  final BoardPalette palette;
  final double opacity;
  final bool sunk;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(BoardMotion.cellRadius);
    return Opacity(
      opacity: opacity.clamp(0, 1),
      child: CustomPaint(
        painter: _CoverPainter(palette.covered, radius, sunk),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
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
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(ground, Colors.black, 0.16)!,
            ground,
            Color.lerp(ground, Colors.white, 0.05)!,
          ],
        ),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.18),
        ),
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
    return AnimatedOpacity(
      key: ValueKey('digit-$row-$col'),
      duration: const Duration(milliseconds: 180),
      opacity: satisfied ? BoardMotion.satisfiedOpacity : 1,
      child: Text(
        label!,
        style: TextStyle(
          color: color,
          fontSize: hidden ? 18 : 22,
          fontWeight: FontWeight.w900,
          height: 1,
          letterSpacing: -0.8,
          shadows: const [
            Shadow(
              color: Color(0xE6101010),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
            Shadow(color: Color(0xCC101010), offset: Offset(1, 0)),
            Shadow(color: Color(0xCC101010), offset: Offset(-1, 0)),
          ],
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
          boxShadow: [
            BoxShadow(
              color: palette.ring.withValues(alpha: 0.55),
              blurRadius: 8,
            ),
          ],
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

class FlagDrop extends StatefulWidget {
  const FlagDrop({super.key});

  @override
  State<FlagDrop> createState() => _FlagDropState();
}

class _FlagDropState extends State<FlagDrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, (1 - t) * -12),
          child: Transform.scale(scale: 0.72 + 0.28 * t, child: child),
        );
      },
      child: CustomPaint(
        size: const Size(16, 18),
        painter: _FlagPainter(cloth: palette.flag, pole: palette.pole),
      ),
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

class _CoverPainter extends CustomPainter {
  const _CoverPainter(this.base, this.radius, this.sunk);

  final Color base;
  final BorderRadius radius;
  final bool sunk;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect).deflate(sunk ? 1.6 : 0.4);
    final top = Color.lerp(base, sunk ? Colors.black : Colors.white, 0.34)!;
    final bottom = Color.lerp(base, sunk ? Colors.white : Colors.black, 0.28)!;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.8, -1),
          end: const Alignment(0.8, 1),
          colors: [top, base, bottom],
          stops: const [0, 0.52, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect.deflate(1.1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x99FFFFFF),
            Color(0x00FFFFFF),
            Color(0x66000000),
          ],
        ).createShader(rect),
    );
    if (!sunk) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.4, size.height * 0.26),
          width: size.width * 0.46,
          height: size.height * 0.18,
        ),
        Paint()..color = const Color(0x38FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CoverPainter oldDelegate) {
    return oldDelegate.base != base || oldDelegate.sunk != sunk;
  }
}

class _CraterPainter extends CustomPainter {
  const _CraterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      size.width * 0.34,
      Paint()..color = const Color(0xFF1A120F),
    );
    canvas.drawCircle(
      center,
      size.width * 0.34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFE28A3A),
    );
    canvas.drawCircle(
      center,
      size.width * 0.08,
      Paint()..color = const Color(0xFFF0C56E),
    );
  }

  @override
  bool shouldRepaint(covariant _CraterPainter oldDelegate) => false;
}

class _MinePainter extends CustomPainter {
  const _MinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center.translate(0, 0.6),
      size.width * 0.3,
      Paint()..color = const Color(0x66000000),
    );
    canvas.drawCircle(center, size.width * 0.28, Paint()..color = color);
    canvas.drawCircle(
      center.translate(-size.width * 0.08, -size.height * 0.08),
      size.width * 0.1,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    final spoke = Paint()
      ..color = color
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final inner = size.width * 0.34;
      final outer = size.width * 0.48;
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        center + Offset(math.cos(angle), math.sin(angle)) * outer,
        spoke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
