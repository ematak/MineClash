import 'package:flutter/material.dart';

import 'board_motion.dart';

/// Mayının üzerinde 1,2 saniyede daralan halka.
///
/// İlerleme `0.75`–`0.90` arasındayken dokunuş mayını bayraklar.
class DefuseOverlayWidget extends StatefulWidget {
  const DefuseOverlayWidget({
    super.key,
    required this.boardKey,
    required this.row,
    required this.col,
    required this.onResolve,
  });

  final GlobalKey boardKey;
  final int row;
  final int col;
  final void Function(bool saved) onResolve;

  static const window = Duration(milliseconds: 1200);
  static const zoneStart = 0.75;
  static const zoneEnd = 0.90;

  @override
  State<DefuseOverlayWidget> createState() => _DefuseOverlayWidgetState();
}

class _DefuseOverlayWidgetState extends State<DefuseOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: DefuseOverlayWidget.window,
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish(false);
      })
      ..forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _finish(bool saved) {
    if (_done) return;
    _done = true;
    widget.onResolve(saved);
  }

  void _tap() {
    final t = _clock.value;
    final saved =
        t >= DefuseOverlayWidget.zoneStart && t <= DefuseOverlayWidget.zoneEnd;
    _finish(saved);
  }

  Offset? _cellCenter(BoxConstraints constraints) {
    final target = widget.boardKey.currentContext;
    final overlay = context.findRenderObject();
    if (target == null || overlay is! RenderBox || !overlay.hasSize) {
      return null;
    }
    final board = target.findRenderObject();
    if (board is! RenderBox || !board.hasSize) return null;
    final origin = BoardMotion.cellOrigin(widget.row, widget.col);
    final local = origin +
        const Offset(BoardMotion.cellSize / 2, BoardMotion.cellSize / 2);
    return overlay.globalToLocal(board.localToGlobal(local));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('defuse-overlay'),
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: ColoredBox(
        color: const Color(0x8C070B10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final center = _cellCenter(constraints) ??
                Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
            return AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final t = _clock.value;
                final inZone = t >= DefuseOverlayWidget.zoneStart &&
                    t <= DefuseOverlayWidget.zoneEnd;
                final scale = 1 - 0.82 * t;
                return Stack(
                  children: [
                    Positioned(
                      left: center.dx - 64,
                      top: center.dy - 64,
                      width: 128,
                      height: 128,
                      child: Transform.scale(
                        scale: 1 - 0.82 * 0.825,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xCC3DDC97),
                              width: 10,
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    Positioned(
                      left: center.dx - 64,
                      top: center.dy - 64,
                      width: 128,
                      height: 128,
                      child: Transform.scale(
                        scale: scale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: inZone
                                  ? const Color(0xFF3DDC97)
                                  : Colors.white,
                              width: 4,
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 28,
                      child: Text(
                        inZone ? 'Şimdi dokun' : 'Yeşil halkada dokun',
                        key: const ValueKey('defuse-hint'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
