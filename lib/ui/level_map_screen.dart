import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

import 'package:mineclash/duel/duel_backend.dart';

import 'board_palette.dart';
import 'campaign_progress.dart';
import 'duel_lobby_screen.dart';
import 'game_screen.dart';
import 'level_badge.dart';

/// Dikey, alttan başlayan bölüm yolu. Her 10. düğüm boss ikonu taşır.
class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({
    super.key,
    required this.progress,
    this.onToggleTheme,
    this.duels,
  });

  final CampaignProgress progress;
  final VoidCallback? onToggleTheme;
  final DuelBackend? duels;

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  static const _slot = 112.0;
  static const _bottom = 78.0;
  final ScrollController _scroll = ScrollController();
  late final List<LevelConfig> _levels = [
    for (var level = 1; level <= widget.progress.levelCount; level++)
      LevelGenerator.forLevel(level),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(int level) async {
    if (!widget.progress.isUnlocked(level)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          levelNumber: level,
          onToggleTheme: widget.onToggleTheme,
          onCleared: (level, stars, {clearTime = Duration.zero}) {
            widget.progress.recordWin(level, stars, clearTime: clearTime);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.progress,
          builder: (context, _) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bölüm haritası',
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Her 5. durak bir boss',
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.duels != null)
                        TextButton(
                          key: const ValueKey('duel-entry'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => DuelLobbyScreen(
                                  backend: widget.duels!,
                                ),
                              ),
                            );
                          },
                          child: const Text('Düello'),
                        ),
                      if (widget.onToggleTheme != null)
                        IconButton(
                          onPressed: widget.onToggleTheme,
                          tooltip: 'Tema',
                          icon: Icon(
                            Icons.brightness_6_rounded,
                            color: palette.ink,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height = _bottom + 40 + _levels.length * _slot;
                      return SingleChildScrollView(
                        key: const ValueKey('level-map-scroll'),
                        controller: _scroll,
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: Stack(
                            children: [
                              CustomPaint(
                                size: Size(width, height),
                                painter: _RoutePainter(
                                  levels: _levels.length,
                                  width: width,
                                  height: height,
                                  slot: _slot,
                                  color: palette.muted.withValues(alpha: 0.45),
                                ),
                              ),
                              for (final config in _levels)
                                _placedNode(config, width, height, palette),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _placedNode(
    LevelConfig config,
    double width,
    double height,
    BoardPalette palette,
  ) {
    final boss = config.isBossLevel;
    final size = boss ? 76.0 : 58.0;
    final center = _centerFor(config.levelNumber, width, height);
    final unlocked = widget.progress.isUnlocked(config.levelNumber);
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size + 22,
      child: LevelNode(
        key: ValueKey('level-node-${config.levelNumber}'),
        level: config.levelNumber,
        unlocked: unlocked,
        current: widget.progress.isCurrent(config.levelNumber),
        stars: widget.progress.starsFor(config.levelNumber),
        badge: badgeForLevel(config),
        palette: palette,
        onTap: unlocked ? () => _open(config.levelNumber) : null,
      ),
    );
  }

  Offset _centerFor(int level, double width, double height) {
    return Offset(
      _xFor(level, width),
      height - (_bottom + (level - 1) * _slot),
    );
  }

  static double _xFor(int level, double width) {
    const lanes = [-0.62, -0.2, 0.28, 0.62];
    return width / 2 + width * 0.34 * lanes[(level - 1) % lanes.length];
  }
}

class LevelNode extends StatelessWidget {
  const LevelNode({
    super.key,
    required this.level,
    required this.unlocked,
    required this.current,
    required this.stars,
    required this.badge,
    required this.palette,
    required this.onTap,
  });

  final int level;
  final bool unlocked;
  final bool current;
  final int stars;
  final LevelBadge? badge;
  final BoardPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final boss = badge != null;
    final fill = unlocked ? palette.surface : palette.board;
    final ink = unlocked ? palette.ink : palette.muted;
    final ring = current || boss ? palette.ring : palette.board;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: boss ? 64 : 52,
            height: boss ? 64 : 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(
                color: boss ? palette.star : ring,
                width: boss || current ? 3 : 1.5,
              ),
            ),
            child: Opacity(
              opacity: unlocked ? 1 : 0.5,
              child: badge != null
                  ? LevelBadgeIcon(
                      key: ValueKey('badge-$level'),
                      badge: badge!,
                      color: unlocked ? palette.ink : palette.muted,
                    )
                  : unlocked
                      ? Text(
                          '$level',
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Icon(Icons.lock_rounded,
                          color: palette.muted, size: 18),
            ),
          ),
          const SizedBox(height: 2),
          if (stars > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Icon(
                    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 11,
                    color: i < stars ? palette.star : palette.muted,
                  ),
              ],
            )
          else if (boss)
            Text(
              '$level',
              style: TextStyle(
                color: palette.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({
    required this.levels,
    required this.width,
    required this.height,
    required this.slot,
    required this.color,
  });

  final int levels;
  final double width;
  final double height;
  final double slot;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path();
    for (var level = 1; level <= levels; level++) {
      final point = Offset(
        _LevelMapScreenState._xFor(level, width),
        height - (_LevelMapScreenState._bottom + (level - 1) * slot),
      );
      if (level == 1) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.levels != levels ||
        oldDelegate.width != width ||
        oldDelegate.height != height;
  }
}
