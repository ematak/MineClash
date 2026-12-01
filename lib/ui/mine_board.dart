import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mineclash/mineclash.dart';

import 'board_motion.dart';
import 'board_palette.dart';
import 'cell_tile.dart';
import 'game_cue.dart';
import 'ghost_cursor.dart';

/// [BoardController] tahtasını dalga ve sisle çizer.
class MineBoard extends StatefulWidget {
  const MineBoard({
    super.key,
    required this.controller,
    required this.onChanged,
    this.claimAction,
    this.inputEnabled = true,
    this.flagMode = false,
    this.anchorKey,
    this.onDefuse,
    this.ghostCell,
    this.scoutCells = const {},
    this.onScoutFinished,
  });

  final BoardController controller;
  final VoidCallback onChanged;
  final GlobalKey? anchorKey;
  final void Function(int row, int col)? onDefuse;
  final (int, int)? ghostCell;

  /// Keşifte bayraklanan kareler. Kısa bir parlama gösterir.
  final Set<(int, int)> scoutCells;
  final void Function(int row, int col)? onScoutFinished;

  /// `true` dönerse hamle yerelde uygulanmaz; düello onu ortak oyuna yazar.
  final bool Function(String action, int row, int col)? claimAction;

  /// `false` iken tahta dokunuşu yok sayılır.
  final bool inputEnabled;

  /// Açıkken dokunuş kareyi açmaz, mayın işareti koyar ya da kaldırır.
  final bool flagMode;

  @override
  State<MineBoard> createState() => MineBoardState();
}

class MineBoardState extends State<MineBoard> with TickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _now = Duration.zero;
  Duration _lastTick = Duration.zero;

  final Set<String> _tracked = {};
  final Map<String, Duration> _started = {};
  final Map<String, Duration> _delay = {};
  var _introFinished = false;

  int? _pressRow;
  int? _pressCol;
  int? _touchRow;
  int? _touchCol;
  Offset? _pressOrigin;
  var _pressMoved = false;
  var _heldFlag = false;
  var _hesitant = false;
  Set<(int, int)> _preview = {};
  Timer? _hesitate;
  Timer? _hold;
  late final AnimationController _glow;
  (int, int)? _waveOrigin;
  (int, int)? _missileSeen;
  Duration? _shakeUntil;
  final ValueNotifier<Duration> _playTime = ValueNotifier(Duration.zero);

  BoardController get _game => widget.controller;

  @override
  void didUpdateWidget(MineBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final strike = _game.missileAt;
    if (strike != null && strike != _missileSeen) {
      _missileSeen = strike;
      _waveOrigin = strike;
    }
    if ((_game.lossReason == LossReason.mine ||
            _game.lossReason == LossReason.wrongFlag) &&
        _shakeUntil == null) {
      _shakeUntil = _now + BoardMotion.shake;
    }
    if (widget.flagMode != oldWidget.flagMode) {
      if (widget.flagMode) {
        _glow.forward();
      } else {
        _glow.reverse();
      }
    }
    _syncReveals(_now);
  }

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.flagMode ? 1 : 0,
    );
    _syncReveals(Duration.zero);
    _ticker = createTicker(_handleTick)..start();
  }

  @override
  void dispose() {
    _hesitate?.cancel();
    _hold?.cancel();
    _glow.dispose();
    _ticker.dispose();
    _playTime.dispose();
    super.dispose();
  }

  void _handleTick(Duration elapsed) {
    final delta = elapsed - _lastTick;
    _lastTick = elapsed;
    _now = elapsed;

    final beforeSecond = _game.elapsed.inSeconds;
    final beforeRemaining = _game.timeRemaining?.inSeconds;
    final beforeMines = _tracksMines ? _mineSignature() : null;
    final result = _game.tick(delta);
    if (_playTime.value != _now) _playTime.value = _now;
    final shifted = beforeMines != null && beforeMines != _mineSignature();
    final secondChanged = _game.elapsed.inSeconds != beforeSecond ||
        _game.timeRemaining?.inSeconds != beforeRemaining;

    if (!mounted) return;
    if (shifted) setState(() {});
    if (shifted ||
        secondChanged ||
        result == MoveResult.lostTime ||
        result == MoveResult.won) {
      widget.onChanged();
    }
  }

  bool get _tracksMines => _game.config.hasMechanic(BossMechanic.shiftingMines);

  String _mineSignature() {
    final buffer = StringBuffer();
    for (final cell in _game.cells) {
      if (cell.isMine) buffer.write('${cell.row}:${cell.col},');
    }
    return buffer.toString();
  }

  void _syncReveals(Duration now) {
    final origin = _waveOrigin;
    for (final cell in _game.cells) {
      if (!cell.isRevealed) continue;
      final key = _key(cell.row, cell.col);
      if (_tracked.contains(key)) continue;
      _tracked.add(key);
      if (!_introFinished) continue;
      final anchor = origin ?? (cell.row, cell.col);
      final distance = math.max(
        (cell.row - anchor.$1).abs(),
        (cell.col - anchor.$2).abs(),
      );
      final step =
          cell.isMine ? BoardMotion.mineStagger : BoardMotion.revealStagger;
      _started[key] = now;
      _delay[key] = step * distance;
    }
    _introFinished = true;
  }

  void _pointerDown(int row, int col, PointerDownEvent event) {
    if (!widget.inputEnabled || _game.isOver) return;
    final cell = _game.cellAt(row, col);
    if (cell == null || !cell.isPlayable) return;
    setState(() {
      _touchRow = row;
      _touchCol = col;
      _pressRow = row;
      _pressCol = col;
      _pressOrigin = event.position;
      _pressMoved = false;
      _heldFlag = false;
      _hesitant = false;
      _preview = cell.isRevealed ? _closedNeighbors(row, col) : {};
    });
    _cancelPressTimers();
    if (widget.flagMode || cell.isRevealed) return;
    _hesitate = Timer(const Duration(milliseconds: 140), () {
      if (!mounted || _pressMoved || _touchRow != row || _touchCol != col) {
        return;
      }
      _hesitant = true;
    });
    _hold = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || _pressMoved || _touchRow != row || _touchCol != col) {
        return;
      }
      final held = _game.cellAt(row, col);
      if (held == null || !held.isPlayable || held.isRevealed) return;
      _heldFlag = true;
      _placeFlag(row, col);
      setState(() {
        _pressRow = null;
        _pressCol = null;
      });
    });
  }

  void _cancelPressTimers() {
    _hesitate?.cancel();
    _hold?.cancel();
  }

  void _pointerMove(PointerMoveEvent event) {
    final origin = _pressOrigin;
    if (origin == null || _pressMoved) return;
    if ((event.position - origin).distance <= 14) return;
    _cancelPressTimers();
    setState(() {
      _pressMoved = true;
      _pressRow = null;
      _pressCol = null;
      _preview = {};
    });
  }

  void _pointerUp(int row, int col) {
    _cancelPressTimers();
    final moved = _pressMoved;
    final heldFlag = _heldFlag;
    final hesitant = _hesitant;
    final sameCell = _touchRow == row && _touchCol == col;
    setState(() {
      _pressRow = null;
      _pressCol = null;
      _touchRow = null;
      _touchCol = null;
      _pressOrigin = null;
      _pressMoved = false;
      _heldFlag = false;
      _hesitant = false;
      _preview = {};
    });
    if (!widget.inputEnabled || !sameCell || moved || _game.isOver) return;
    final cell = _game.cellAt(row, col);
    if (cell == null || !cell.isPlayable) return;
    if (cell.isRevealed) {
      if (_canChord(row, col)) _activate(row, col);
      return;
    }
    if (widget.flagMode) {
      _placeFlag(row, col);
      return;
    }
    if (heldFlag || hesitant) return;
    if (!cell.isFlagged) _activate(row, col);
  }

  void _placeFlag(int row, int col) {
    if (widget.claimAction?.call('flag', row, col) == true) return;
    final result = _game.toggleFlag(row, col);
    if (result != MoveResult.ignored) {
      GameCue.shared.flagPlaced();
    }
    setState(() {});
    widget.onChanged();
  }

  void _pointerCancel() {
    _cancelPressTimers();
    setState(() {
      _pressRow = null;
      _pressCol = null;
      _touchRow = null;
      _touchCol = null;
      _pressOrigin = null;
      _pressMoved = false;
      _heldFlag = false;
      _hesitant = false;
      _preview = {};
    });
  }

  Set<(int, int)> _closedNeighbors(int row, int col) {
    final neighbors = BoardGeometry.playableNeighbors(_game.board, row, col);
    return {
      for (final neighbor in neighbors)
        if (!neighbor.isRevealed && !neighbor.isFlagged)
          (neighbor.row, neighbor.col),
    };
  }

  bool _canChord(int row, int col) {
    final cell = _game.cellAt(row, col);
    if (cell == null ||
        !cell.isRevealed ||
        cell.isMine ||
        cell.adjacentMines <= 0) {
      return false;
    }
    final neighbors = BoardGeometry.playableNeighbors(_game.board, row, col);
    final resolved =
        neighbors.where((neighbor) => neighbor.isFlagged || neighbor.isBusted);
    if (resolved.length != cell.adjacentMines) return false;
    for (final neighbor in neighbors) {
      if (!neighbor.isRevealed && !neighbor.isFlagged && neighbor.isMine) {
        return false;
      }
    }
    return true;
  }

  void _activate(int row, int col) {
    final cell = _game.cellAt(row, col);
    if (cell == null || !cell.isPlayable) return;
    final action = cell.isRevealed
        ? 'chord'
        : !cell.isFlagged
            ? 'reveal'
            : null;
    if (action == null) return;
    if (widget.claimAction?.call(action, row, col) == true) return;
    _waveOrigin = (row, col);
    _game.comboFactor = 1;
    final MoveResult result;
    if (action == 'chord') {
      result = _game.chord(row, col);
    } else {
      result = _game.reveal(row, col);
    }
    if (result == MoveResult.defuse) {
      widget.onDefuse?.call(row, col);
      setState(() {});
      widget.onChanged();
      return;
    }
    if (result == MoveResult.updated || result == MoveResult.lostMine) {
      GameCue.shared.cellRevealed();
    }
    if (_game.lossReason == LossReason.mine ||
        _game.lossReason == LossReason.wrongFlag) {
      _shakeUntil = _now + BoardMotion.shake;
    }
    _syncReveals(_now);
    setState(() {});
    widget.onChanged();
  }

  bool _satisfied(CellModel cell) {
    if (!cell.isRevealed || cell.isMine || cell.adjacentMines <= 0) {
      return false;
    }
    final neighbors = BoardGeometry.playableNeighbors(
      _game.board,
      cell.row,
      cell.col,
    );
    for (final neighbor in neighbors) {
      if (neighbor.isMine && !neighbor.isFlagged && !neighbor.isBusted) {
        return false;
      }
      if (neighbor.isFlagged && !neighbor.isMine) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    final config = _game.config;
    final size = BoardMotion.boardSize(config.rows, config.cols);
    final fog = config.hasMechanic(BossMechanic.fogOfWar);

    const glow = Color(0xFFE25B2A);
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, child) {
        final t = _glow.value;
        return DecoratedBox(
          key: const ValueKey('board-frame'),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Color.lerp(palette.ring, glow, t)!,
              width: 1.25 + 1.35 * t,
            ),
            boxShadow: [
              BoxShadow(
                color: glow.withValues(alpha: 0.55 * t),
                blurRadius: 10 + 20 * t,
                spreadRadius: 1.4 * t,
              ),
              BoxShadow(
                color: palette.ring.withValues(alpha: 0.28 * (1 - t)),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 28,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: child,
        );
      },
      child: SizedBox(
        key: widget.anchorKey,
        width: size.width,
        height: size.height,
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _playTime,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_shakeOffset(_playTime.value), 0),
                  child: child,
                );
              },
              child: Stack(
                children: [
                  for (var row = 0; row < config.rows; row++)
                    for (var col = 0; col < config.cols; col++)
                      if (config.isCellActive(row, col))
                        Positioned(
                          left: BoardMotion.cellOrigin(row, col).dx,
                          top: BoardMotion.cellOrigin(row, col).dy,
                          child: RepaintBoundary(
                            child: _ClockedTile(
                              clock: _playTime,
                              revealed: _game.cellAt(row, col)!.isRevealed,
                              started: _started[_key(row, col)],
                              delay: _delay[_key(row, col)] ?? Duration.zero,
                              tile: (progress) => CellTile(
                                key: ValueKey('cell-$row-$col'),
                                row: row,
                                col: col,
                                palette: palette,
                                openProgress: progress,
                                pressed:
                                    (_pressRow == row && _pressCol == col) ||
                                        _preview.contains((row, col)),
                                selected: false,
                                flagged: _game.cellAt(row, col)!.isFlagged,
                                satisfied: _satisfied(_game.cellAt(row, col)!),
                                inFog: fog && !_game.isInClearView(row, col),
                                label: _label(row, col),
                                mine: _game.cellAt(row, col)!.isMine &&
                                    _game.cellAt(row, col)!.isRevealed,
                                hitMine: (_game.lossReason == LossReason.mine ||
                                        _game.lossReason ==
                                            LossReason.wrongFlag) &&
                                    _waveOrigin == (row, col),
                                busted: _game.cellAt(row, col)!.isBusted,
                                scouted: widget.scoutCells.contains((row, col)),
                                onScoutFinished: () =>
                                    widget.onScoutFinished?.call(row, col),
                                onPointerDown: (event) =>
                                    _pointerDown(row, col, event),
                                onPointerMove: _pointerMove,
                                onPointerUp: (_) => _pointerUp(row, col),
                                onPointerCancel: (_) => _pointerCancel(),
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            ),
            if (widget.ghostCell case final ghost?)
              GhostCursorWidget(row: ghost.$1, col: ghost.$2),
          ],
        ),
      ),
    );
  }

  String? _label(int row, int col) {
    final cell = _game.cellAt(row, col)!;
    if (!cell.isRevealed || cell.isMine) return null;
    final label = _game.revealedLabel(row, col);
    if (label == null || label.isEmpty) return null;
    return label;
  }

  double _shakeOffset(Duration now) {
    final until = _shakeUntil;
    if (until == null || now >= until) return 0;
    final total = BoardMotion.shake.inMilliseconds;
    final left = (until - now).inMilliseconds;
    final t = 1 - left / total;
    return math.sin(t * math.pi * 6) * (1 - t) * 6;
  }

  String _key(int row, int col) => '$row:$col';
}

class _ClockedTile extends StatefulWidget {
  const _ClockedTile({
    required this.clock,
    required this.revealed,
    required this.started,
    required this.delay,
    required this.tile,
  });

  final ValueNotifier<Duration> clock;
  final bool revealed;
  final Duration? started;
  final Duration delay;
  final Widget Function(double progress) tile;

  @override
  State<_ClockedTile> createState() => _ClockedTileState();
}

class _ClockedTileState extends State<_ClockedTile> {
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _progress = _compute(widget.clock.value);
    widget.clock.addListener(_onClock);
  }

  @override
  void didUpdateWidget(_ClockedTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clock != widget.clock) {
      oldWidget.clock.removeListener(_onClock);
      widget.clock.addListener(_onClock);
    }
    final next = _compute(widget.clock.value);
    if (next != _progress) _progress = next;
  }

  @override
  void dispose() {
    widget.clock.removeListener(_onClock);
    super.dispose();
  }

  void _onClock() {
    final next = _compute(widget.clock.value);
    if (next == _progress) return;
    setState(() => _progress = next);
  }

  double _compute(Duration now) {
    if (!widget.revealed) return 0;
    final started = widget.started;
    if (started == null) return 1;
    final elapsed = now - started - widget.delay;
    if (elapsed <= Duration.zero) return 0;
    final t =
        elapsed.inMicroseconds / BoardMotion.revealDuration.inMicroseconds;
    if (t >= 1) return 1;
    return t;
  }

  @override
  Widget build(BuildContext context) => widget.tile(_progress);
}
