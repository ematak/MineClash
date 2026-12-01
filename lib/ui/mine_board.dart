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

  bool get _clockNeeded => _shakeUntil != null && _now < _shakeUntil!;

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
  }

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.flagMode ? 1 : 0,
    );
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
    // Sadece açılma/sarsıntı varken her kareyi uyandır — sürekli rebuild yok.
    if (_clockNeeded && _playTime.value != _now) {
      _playTime.value = _now;
    }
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
      if (_playTime.value != _now) _playTime.value = _now;
    }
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
    final satisfied = <(int, int)>{};
    for (final cell in _game.cells) {
      if (_satisfied(cell)) satisfied.add((cell.row, cell.col));
    }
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
              width: 1.25 + 1.2 * t,
            ),
            boxShadow: [
              if (t > 0.01)
                BoxShadow(
                  color: glow.withValues(alpha: 0.45 * t),
                  blurRadius: 8 + 10 * t,
                  spreadRadius: t,
                ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 6),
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
                final dx = _shakeOffset(_playTime.value);
                if (dx == 0) return child!;
                return Transform.translate(offset: Offset(dx, 0), child: child);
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
                            child: _buildCell(row, col, palette, fog, satisfied),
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

  Widget _buildCell(
    int row,
    int col,
    BoardPalette palette,
    bool fog,
    Set<(int, int)> satisfied,
  ) {
    final cell = _game.cellAt(row, col)!;
    final lost = _game.lossReason == LossReason.mine ||
        _game.lossReason == LossReason.wrongFlag;
    return CellTile(
      key: ValueKey('cell-$row-$col'),
      row: row,
      col: col,
      palette: palette,
      // Dalga/Opacity yok: tek karede aç — flood kasmasının asıl nedeni buydu.
      openProgress: cell.isRevealed ? 1 : 0,
      pressed: (_pressRow == row && _pressCol == col) ||
          _preview.contains((row, col)),
      selected: false,
      flagged: cell.isFlagged,
      satisfied: satisfied.contains((row, col)),
      inFog: fog && !_game.isInClearView(row, col),
      label: _label(cell),
      mine: cell.isMine && cell.isRevealed,
      hitMine: lost && _waveOrigin == (row, col),
      busted: cell.isBusted,
      scouted: widget.scoutCells.contains((row, col)),
      onScoutFinished: () => widget.onScoutFinished?.call(row, col),
      onPointerDown: (event) => _pointerDown(row, col, event),
      onPointerMove: _pointerMove,
      onPointerUp: (_) => _pointerUp(row, col),
      onPointerCancel: (_) => _pointerCancel(),
    );
  }

  String? _label(CellModel cell) {
    if (!cell.isRevealed || cell.isMine) return null;
    final label = _game.revealedLabel(cell.row, cell.col);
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
}
