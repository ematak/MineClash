import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

import '../board_palette.dart';

/// Zamana karşı boss katmanı: geri sayım ve +3 saniye dilimi.
class TimeAttackLayer extends StatelessWidget {
  const TimeAttackLayer({
    super.key,
    required this.remaining,
    required this.cellsUntilBonus,
    required this.urgent,
  });

  final Duration remaining;
  final int cellsUntilBonus;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    final clock = _clock(remaining);
    final gained = BossTuning.timeBonusEveryReveals - cellsUntilBonus;
    final clockColor = urgent ? palette.flag : palette.ink;

    return DecoratedBox(
      key: const ValueKey('time-attack-layer'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: urgent ? palette.flag : palette.ring.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LevelHourglass(color: clockColor),
                const SizedBox(width: 8),
                Text(
                  'Zamana karşı',
                  style: TextStyle(
                    color: palette.ring,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  clock,
                  style: TextStyle(
                    color: clockColor,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$cellsUntilBonus kare sonra +${BossTuning.timeBonusSeconds} sn',
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < BossTuning.timeBonusEveryReveals; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right:
                            i == BossTuning.timeBonusEveryReveals - 1 ? 0 : 3,
                      ),
                      child: DecoratedBox(
                        key: ValueKey(
                          'time-pip-$i-${i < gained ? 'on' : 'off'}',
                        ),
                        decoration: BoxDecoration(
                          color: i < gained ? palette.ring : palette.board,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const SizedBox(height: 6),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LevelHourglass extends StatelessWidget {
  const LevelHourglass({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(16, 16),
      painter: _HourglassPainter(color),
    );
  }
}

class _HourglassPainter extends CustomPainter {
  const _HourglassPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.15, size.height * 0.12)
      ..lineTo(size.width * 0.85, size.height * 0.12)
      ..lineTo(size.width * 0.5, size.height * 0.5)
      ..lineTo(size.width * 0.85, size.height * 0.88)
      ..lineTo(size.width * 0.15, size.height * 0.88)
      ..lineTo(size.width * 0.5, size.height * 0.5)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HourglassPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

String _clock(Duration duration) {
  final seconds = duration.inSeconds.clamp(0, 359999);
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}
