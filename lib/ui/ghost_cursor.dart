import 'package:flutter/material.dart';

import 'board_motion.dart';

/// Rakibin son dokunduğu kareye 300 ms'de kayan kırmızı ışıma.
class GhostCursorWidget extends StatelessWidget {
  const GhostCursorWidget({super.key, required this.row, required this.col});

  final int row;
  final int col;

  @override
  Widget build(BuildContext context) {
    final origin = BoardMotion.cellOrigin(row, col);
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      left: origin.dx + BoardMotion.cellSize / 2 - 30,
      top: origin.dy + BoardMotion.cellSize / 2 - 30,
      width: 60,
      height: 60,
      child: const IgnorePointer(
        child: DecoratedBox(
          key: ValueKey('ghost-cursor'),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x99FF3B30), Color(0x00FF3B30)],
            ),
          ),
        ),
      ),
    );
  }
}
