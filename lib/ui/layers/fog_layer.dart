import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

import '../board_palette.dart';

/// Sisli vadi katmanı. Tahtadaki örtü [FogVeil] ile aynı görüş kuralını anlatır.
class FogLayer extends StatelessWidget {
  const FogLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    final span = BossTuning.fogChebyshevRadius * 2 + 1;

    return DecoratedBox(
      key: const ValueKey('fog-layer'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CustomPaint(
              size: const Size(22, 16),
              painter: _FogStripes(palette.ring),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sisli vadi · görüş $span×$span',
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FogStripes extends CustomPainter {
  const _FogStripes(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.22 + i * 0.28);
      final inset = size.width * (0.04 + (i == 1 ? 0.12 : 0));
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FogStripes oldDelegate) {
    return oldDelegate.color != color;
  }
}
