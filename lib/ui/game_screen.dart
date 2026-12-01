import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

import '../ads/ads.dart';
import '../ads/ads_service.dart';
import 'board_motion.dart';
import 'board_palette.dart';
import 'campaign_progress.dart';
import 'city_theme.dart';
import 'defuse_overlay.dart';
import 'layers/fog_layer.dart';
import 'layers/time_attack_layer.dart';
import 'game_cue.dart';
import 'mine_board.dart';
import 'missile_overlay.dart';
import 'place_scenes.dart';
import 'player_profile.dart';

/// Kampanya bölümünün oyun ekranı.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.levelNumber = 1,
    this.controller,
    this.seed,
    this.onToggleTheme,
    this.onCleared,
    this.onMove,
    this.title,
    this.caption,
    this.banner,
    this.duelResult,
    this.foot,
    this.claimAction,
    this.inputEnabled = true,
    this.ghostCell,
    this.progress,
    this.profile,
    this.ads,
    this.allowLevelAdvance = true,
    this.clearGoldOverride,
  });

  final int levelNumber;
  final BoardController? controller;
  final int? seed;
  final VoidCallback? onToggleTheme;
  /// [clearTime] bölümü bitirme süresi (rekor için).
  final void Function(int level, int stars, {Duration clearTime})? onCleared;
  final VoidCallback? onMove;
  final String? title;
  final String? caption;
  final Widget? banner;
  final String? duelResult;
  final Widget? foot;
  final bool Function(String action, int row, int col)? claimAction;
  final bool inputEnabled;
  final (int, int)? ghostCell;
  final CampaignProgress? progress;
  final PlayerProfile? profile;
  final AdsService? ads;

  /// false ise Sonraki + interstitial kapalı (günlük tur).
  final bool allowLevelAdvance;

  /// Verilirse temizleme altını kampanya yıldızına bakmadan bu değer olur.
  final int? clearGoldOverride;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final TransformationController _view = TransformationController();
  final GlobalKey _anchor = GlobalKey();
  final ValueNotifier<int> _hudTick = ValueNotifier(0);
  BoardController? _owned;
  late int _level;
  var _attempt = 0;
  var _fitted = false;
  var _fitPending = false;
  Size? _fitSlot;
  var _reportedClear = false;
  var _perkChosen = true;
  var _goldEarned = 0;
  String? _rankNote;
  (int, int)? _defuseAt;
  (int, int)? _flight;
  var _flightSpent = false;
  var _flagMode = false;
  var _reviveUsed = false;
  var _adBusy = false;
  _DockAsk? _ask;
  final Set<(int, int)> _scoutGlow = {};

  BoardController get _game => widget.controller ?? _owned!;

  AdsService get _ads => widget.ads ?? Ads.instance;

  @override
  void initState() {
    super.initState();
    _level = widget.controller?.config.levelNumber ?? widget.levelNumber;
    if (widget.controller == null) _owned = _create(_level);
    GameCue.shared.levelOpened();
  }

  @override
  void didUpdateWidget(GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null ||
        oldWidget.levelNumber == widget.levelNumber) {
      return;
    }
    _level = widget.levelNumber;
    _attempt = 0;
    _owned = _create(_level);
    _fitted = false;
    _reportedClear = false;
    _goldEarned = 0;
    _rankNote = null;
    _scoutGlow.clear();
    _defuseAt = null;
    _flight = null;
    _flightSpent = false;
    _flagMode = false;
    _reviveUsed = false;
    _adBusy = false;
    _ask = null;
    GameCue.shared.levelOpened();
  }

  @override
  void dispose() {
    _view.dispose();
    _hudTick.dispose();
    super.dispose();
  }

  void _bumpHud() {
    if (!mounted) return;
    _hudTick.value++;
  }

  BoardController _create(int level) {
    final board = BoardController(
      config: LevelGenerator.forLevel(level),
      seed: widget.seed ?? (level * 100 + _attempt),
    );
    board.offerDefuse = true;
    board.regionModifier = const SampleCityRepository().modifierFor(level);
    return board;
  }

  void _restart() {
    if (widget.controller != null) return;
    setState(() {
      _attempt++;
      _owned = _create(_level);
      _fitted = false;
      _reportedClear = false;
      _goldEarned = 0;
      _rankNote = null;
      _defuseAt = null;
      _flight = null;
      _flightSpent = false;
      _flagMode = false;
      _reviveUsed = false;
      _adBusy = false;
      _ask = null;
      _scoutGlow.clear();
    });
    GameCue.shared.levelOpened();
  }

  void _harvestScout() {
    _scoutGlow.addAll(_game.takeDiscoveries());
  }

  void _endScoutGlow(int row, int col) {
    if (!_scoutGlow.remove((row, col))) return;
    setState(() {});
  }

  bool _spendPerk(PreGamePerk perk) {
    final progress = widget.progress;
    if (progress == null) return false;
    if (progress.take(perk)) return true;
    if (!progress.buy(perk)) return false;
    return progress.take(perk);
  }

  void _useWideOpening() {
    if (!_game.isFirstClick || _game.wideOpeningReady || _game.isOver) return;
    if (!_spendPerk(PreGamePerk.wideOpening)) return;
    _game.openWideStart();
    _harvestScout();
    _reportClear();
    widget.onMove?.call();
    setState(() {});
  }

  void _useMineDiscovery() {
    if (_game.isOver || _game.scoutableMines <= 0) return;
    if (!_spendPerk(PreGamePerk.autoScout)) return;
    if (!_game.layoutReady) {
      _game.discoverMines();
      _game.dealOpening();
    } else {
      _game.discoverMines();
    }
    _harvestScout();
    setState(() {});
  }

  void _openDefuse(int row, int col) {
    setState(() => _defuseAt = (row, col));
  }

  void _resolveDefuse(bool saved) {
    final at = _defuseAt;
    if (!mounted || at == null) return;
    setState(() => _defuseAt = null);
    final result = _game.settleDefuse(at.$1, at.$2, saved: saved);
    if (saved && result == MoveResult.updated) {
      GameCue.shared.flagPlaced();
    }
  }

  Future<void> _next() async {
    if (!widget.allowLevelAdvance) return;
    if (widget.controller != null || _adBusy) return;
    final cleared = _game.config.levelNumber;
    if (Ads.shouldOfferLevelInterstitial(cleared)) {
      setState(() => _adBusy = true);
      try {
        // Yüklenemezse false döner; bölüm yine de ilerler.
        await _ads.showInterstitial();
      } catch (_) {
        // Reklam hatası oyunu kilitlemesin.
      } finally {
        if (mounted) setState(() => _adBusy = false);
      }
      if (!mounted) return;
    }
    setState(() {
      _level++;
      _attempt = 0;
      _owned = _create(_level);
      _fitted = false;
      _reportedClear = false;
      _goldEarned = 0;
      _rankNote = null;
      _defuseAt = null;
      _flight = null;
      _flightSpent = false;
      _flagMode = false;
      _reviveUsed = false;
      _ask = null;
      _scoutGlow.clear();
    });
    GameCue.shared.levelOpened();
  }

  Future<void> _continueAfterMine() async {
    if (_reviveUsed ||
        _adBusy ||
        _game.lossReason != LossReason.mine ||
        widget.progress == null) {
      return;
    }
    setState(() => _adBusy = true);
    try {
      final earned = await _ads.showRewardedContinue();
      if (!mounted) return;
      if (!earned) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reklam yüklenemedi veya tamamlanmadı'),
          ),
        );
        return;
      }
      if (!_game.reviveFromMine()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Devam edilemedi, tekrar dene')),
        );
        return;
      }
      setState(() {
        _reviveUsed = true;
        _ask = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reklam açılamadı')),
      );
    } finally {
      if (mounted) setState(() => _adBusy = false);
    }
  }

  void _openAsk(_DockAsk ask) {
    setState(() => _ask = ask);
  }

  void _confirmAsk() {
    final ask = _ask;
    if (ask == null) return;
    setState(() => _ask = null);
    switch (ask) {
      case _DockAsk.wide:
        _useWideOpening();
      case _DockAsk.scout:
        _useMineDiscovery();
      case _DockAsk.missile:
        _launchMissile();
    }
  }

  void _launchMissile() {
    final progress = widget.progress;
    if (progress == null || widget.controller != null || _flight != null) {
      return;
    }
    if (_game.isOver || _defuseAt != null || !_perkChosen) return;
    if (!_game.layoutReady) _game.dealOpening();
    final aim = _game.aimMineMissile();
    if (aim == null) return;
    if (progress.missiles <= 0 && !progress.buyMissile()) return;
    setState(() {
      _flight = aim;
      _flightSpent = false;
    });
  }

  void _impactMissile() {
    final aim = _flight;
    final progress = widget.progress;
    if (aim == null || progress == null || _flightSpent) return;
    final result = _game.deployMineMissile(aim.$1, aim.$2);
    if (result == MoveResult.ignored) return;
    if (!progress.takeMissile()) return;
    _flightSpent = true;
    if (mounted) setState(() {});
  }

  void _finishMissile() {
    if (!mounted) return;
    setState(() {
      _flight = null;
      _flightSpent = false;
    });
  }

  void _reportClear() {
    if (_reportedClear || !_game.isWon) return;
    _reportedClear = true;
    final level = _game.config.levelNumber;
    final overrideGold = widget.clearGoldOverride;
    if (overrideGold != null) {
      _goldEarned = overrideGold < 0 ? 0 : overrideGold;
    } else {
      final fresh =
          widget.progress != null && widget.progress!.starsFor(level) == 0;
      _goldEarned = fresh ? LevelRules.goldFor(level) : 0;
    }
    final profile = widget.profile;
    if (profile != null) {
      final place = profile.placeForClear(level, _game.elapsed);
      _rankNote = levelRankMessage(place);
    } else {
      _rankNote = null;
    }
    widget.onCleared?.call(
      level,
      _game.stars(),
      clearTime: _game.elapsed,
    );
    GameCue.shared.levelCleared();
  }

  void _scheduleFit(BoxConstraints constraints) {
    if (!constraints.maxWidth.isFinite || !constraints.maxHeight.isFinite) {
      return;
    }
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    if (width <= 0 || height <= 0) return;
    final slot = _fitSlot;
    if (_fitted &&
        slot != null &&
        (slot.width - width).abs() < 12 &&
        (slot.height - height).abs() < 12) {
      return;
    }
    if (_fitPending) return;
    _fitPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitPending = false;
      if (!mounted) return;
      final board = BoardMotion.boardSize(
        _game.config.rows,
        _game.config.cols,
      );
      final scale = math
          .min(width / board.width, height / board.height)
          .clamp(BoardMotion.minZoom, BoardMotion.maxZoom)
          .toDouble();
      final dx = (width - board.width * scale) / 2;
      final dy = (height - board.height * scale) / 2;
      _fitted = true;
      _fitSlot = Size(width, height);
      _view.value = Matrix4.identity()
        ..translate(dx, dy)
        ..scale(scale);
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return CityBoardTheme(
      levelNumber: game.config.levelNumber,
      child: Builder(
        builder: (context) {
          return _boardScreen(context, game);
        },
      ),
    );
  }

  Widget _boardScreen(BuildContext context, BoardController game) {
    final palette = BoardPalette.of(context);
    final timeAttack = game.config.hasMechanic(BossMechanic.timeAttack);
    final fog = game.config.hasMechanic(BossMechanic.fogOfWar);
    final boardKey = ValueKey(
      '${game.config.levelNumber}-$_attempt-${identityHashCode(game)}',
    );

    final scene = PlaceScenes.forName(
      const SampleCityRepository()
          .findLevel(game.config.levelNumber)
          ?.districtName,
    );
    final spot = _levelSpot(game.config.levelNumber);
    final followLevel = widget.controller == null &&
        (widget.progress != null ||
            widget.title == null ||
            game.config.levelNumber != widget.levelNumber);
    final perkLabel = _perkLabel(game.perk);
    final duelLocked = widget.controller != null &&
        !widget.inputEnabled &&
        widget.duelResult == null;
    return Scaffold(
      backgroundColor: const Color(0xFF0C5C38),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: scene == null
                  ? const _MineFieldGround()
                  : _PlaceBackdrop(asset: scene),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: Column(
                children: [
                  _GlassShelf(
                    palette: palette,
                    child: ListenableBuilder(
                      listenable: _hudTick,
                      builder: (context, _) {
                        final live = _game;
                        final liveClock =
                            live.timeRemaining ?? live.elapsed;
                        final liveUrgent = live.timeRemaining != null &&
                            live.timeRemaining!.inSeconds <= 10;
                        return Column(
                          children: [
                            _Header(
                              palette: palette,
                              title: followLevel && spot != null
                                  ? spot.district
                                  : widget.title ??
                                      spot?.district ??
                                      'Bölüm ${live.config.levelNumber}',
                              caption: followLevel && spot != null
                                  ? '${spot.city} · ${spot.hint}'
                                  : widget.caption ??
                                      _bossCaption(live.config),
                              scene: null,
                              sceneHeight: 0,
                              onBack: Navigator.of(context).canPop()
                                  ? () => Navigator.of(context).pop()
                                  : null,
                              onRestart: widget.controller == null
                                  ? _restart
                                  : null,
                              onToggleTheme: widget.onToggleTheme,
                              gold: widget.progress?.gold,
                            ),
                            const SizedBox(height: 2),
                            _Stats(
                              palette: palette,
                              mines: live.remainingMines,
                              clock: _clock(liveClock),
                              urgent: liveUrgent,
                              showClock: !timeAttack,
                              progress: live.clearProgress,
                            ),
                            if (widget.banner != null) ...[
                              const SizedBox(height: 4),
                              widget.banner!,
                            ],
                            if (timeAttack) ...[
                              const SizedBox(height: 6),
                              TimeAttackLayer(
                                remaining: live.timeRemaining ??
                                    const Duration(
                                      seconds:
                                          BossTuning.timeAttackStartSeconds,
                                    ),
                                cellsUntilBonus: live.cellsUntilTimeBonus,
                                urgent: liveUrgent,
                              ),
                            ],
                            if (fog) ...[
                              const SizedBox(height: 6),
                              const FogLayer(),
                            ],
                            if (perkLabel != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                perkLabel,
                                key: const ValueKey('perk-label'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            if (live.combo > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Kombo ×${live.combo}',
                                key: const ValueKey('combo-count'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  Opacity(
                    opacity: duelLocked ? 0.4 : 1,
                    child: IgnorePointer(
                      ignoring: duelLocked,
                      child: _DigFlagSwitch(
                        flagMode: _flagMode,
                        onChanged: (flag) {
                          if (flag == _flagMode) return;
                          setState(() => _flagMode = flag);
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    key: const ValueKey('board-slot'),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        _scheduleFit(constraints);
                        return Opacity(
                          opacity: duelLocked ? 0.4 : 1,
                          child: InteractiveViewer(
                            transformationController: _view,
                            panEnabled: false,
                            scaleEnabled: false,
                            constrained: false,
                            minScale: BoardMotion.minZoom,
                            maxScale: BoardMotion.maxZoom,
                            boundaryMargin: EdgeInsets.zero,
                            child: MineBoard(
                              key: boardKey,
                              controller: game,
                              anchorKey: _anchor,
                              ghostCell: widget.ghostCell,
                              flagMode: _flagMode,
                              inputEnabled: widget.inputEnabled &&
                                  _perkChosen &&
                                  _defuseAt == null &&
                                  _flight == null,
                              claimAction: widget.claimAction,
                              scoutCells: _scoutGlow,
                              onScoutFinished: _endScoutGlow,
                              onDefuse: game.offerDefuse ? _openDefuse : null,
                              onChanged: () {
                                _reportClear();
                                final scoutBefore = _scoutGlow.length;
                                _harvestScout();
                                widget.onMove?.call();
                                if (!mounted) return;
                                final scoutChanged =
                                    _scoutGlow.length != scoutBefore;
                                if (game.isOver || scoutChanged) {
                                  setState(() {});
                                } else {
                                  _bumpHud();
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (widget.progress != null &&
                      widget.controller == null &&
                      !game.isOver) ...[
                    if (_ask != null && _flight == null) ...[
                      const SizedBox(height: 4),
                      _PowerAsk(
                        kind: _ask!,
                        progress: widget.progress!,
                        onUse: _confirmAsk,
                        onClose: () => setState(() => _ask = null),
                      ),
                    ],
                    const SizedBox(height: 4),
                    RepaintBoundary(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _PowerDock(
                                palette: palette,
                                progress: widget.progress!,
                                wideEnabled: game.isFirstClick &&
                                    !game.wideOpeningReady &&
                                    _perkChosen &&
                                    _defuseAt == null &&
                                    _flight == null,
                                wideArmed:
                                    game.wideOpeningReady && game.isFirstClick,
                                wideClosed: !game.isFirstClick,
                                scoutEnabled: _perkChosen &&
                                    _defuseAt == null &&
                                    _flight == null &&
                                    game.scoutableMines > 0,
                                onWide: () => _openAsk(_DockAsk.wide),
                                onScout: () => _openAsk(_DockAsk.scout),
                              ),
                              const SizedBox(width: 18),
                              _MissileBar(
                                palette: palette,
                                stock: widget.progress!.missiles,
                                enabled: _flight == null &&
                                    _perkChosen &&
                                    _defuseAt == null &&
                                    !game.isOver,
                                onPressed: () => _openAsk(_DockAsk.missile),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          SizedBox(
                            height: 14,
                            child: Text(
                              widget.progress!.missiles > 0
                                  ? '${PerkOffer.missileTitle} · ${widget.progress!.missiles}'
                                  : '${PerkOffer.missileTitle} · ${PerkOffer.missilePriceLabel}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFFF3D0),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (widget.duelResult == null && game.isOver) ...[
                    const SizedBox(height: 4),
                    _ResultPopup(
                      palette: palette,
                      won: game.isWon,
                      reason: game.lossReason,
                      stars: game.stars(),
                      clock: _clock(game.elapsed),
                      goldEarned: _goldEarned,
                      rankNote: game.isWon ? _rankNote : null,
                      busy: _adBusy,
                      onRestart: widget.controller == null ? _restart : null,
                      onNext: widget.allowLevelAdvance &&
                              widget.controller == null &&
                              game.isWon
                          ? _next
                          : null,
                      onContinue: widget.progress != null &&
                              !game.isWon &&
                              game.lossReason == LossReason.mine &&
                              !_reviveUsed
                          ? _continueAfterMine
                          : null,
                    ),
                  ],
                  if (widget.duelResult != null) ...[
                    const SizedBox(height: 4),
                    _DuelResult(palette: palette, title: widget.duelResult!),
                  ],
                  if (widget.foot != null) ...[
                    const SizedBox(height: 4),
                    widget.foot!,
                  ],
                ],
              ),
            ),
          ),
          if (_flight case final flight?)
            Positioned.fill(
              child: MissileStrikeOverlay(
                boardKey: _anchor,
                row: flight.$1,
                col: flight.$2,
                onImpact: _impactMissile,
                onFinished: _finishMissile,
              ),
            ),
          if (_defuseAt case final defuse?)
            Positioned.fill(
              child: DefuseOverlayWidget(
                boardKey: _anchor,
                row: defuse.$1,
                col: defuse.$2,
                onResolve: _resolveDefuse,
              ),
            ),
        ],
      ),
    );
  }
}

class _MineFieldGround extends StatelessWidget {
  const _MineFieldGround();

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return CustomPaint(
      painter: _FieldPainter(palette),
      child: const SizedBox.expand(),
    );
  }
}

class _FieldPainter extends CustomPainter {
  const _FieldPainter(this.palette);

  final BoardPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFF1B8A52),
            Color(0xFF127445),
            Color(0xFF0A5534),
          ],
          stops: const [0, 0.46, 1],
        ).createShader(rect),
    );
    _bloom(
      canvas,
      size,
      const Alignment(0, -1),
      const Color(0xFF3DB872).withValues(alpha: 0.45),
      0.8,
    );
    final dot = Paint()..color = const Color(0x14FFFFFF);
    const step = 26.0;
    for (var y = 8.0; y < size.height; y += step) {
      final shift = ((y / step).round().isEven) ? 0.0 : step / 2;
      for (var x = 8.0 + shift; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.15, dot);
      }
    }
  }

  void _bloom(
    Canvas canvas,
    Size size,
    Alignment align,
    Color color,
    double radiusFactor,
  ) {
    final center = align.alongSize(size);
    final radius = size.shortestSide * radiusFactor;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _FieldPainter oldDelegate) {
    return oldDelegate.palette.background != palette.background ||
        oldDelegate.palette.ring != palette.ring;
  }
}

class _GlassShelf extends StatelessWidget {
  const _GlassShelf({required this.palette, required this.child});

  final BoardPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    assert(palette == palette);
    return child;
  }
}

class _PlaceBackdrop extends StatelessWidget {
  const _PlaceBackdrop({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cache = (width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(320, 720)
        .toInt();
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          cacheWidth: cache,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) =>
              const _MineFieldGround(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xE60C5C38),
                Color(0x99127546),
                Color(0xE60C5C38),
              ],
              stops: [0, 0.5, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.palette,
    required this.title,
    required this.caption,
    required this.scene,
    required this.sceneHeight,
    required this.onBack,
    required this.onRestart,
    required this.onToggleTheme,
    this.gold,
  });

  final BoardPalette palette;
  final String title;
  final String caption;
  final String? scene;
  final double sceneHeight;
  final VoidCallback? onBack;
  final VoidCallback? onRestart;
  final VoidCallback? onToggleTheme;
  final int? gold;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        if (onBack != null)
          _WoodOrb(
            tooltip: 'Harita',
            icon: Icons.arrow_back_rounded,
            onPressed: onBack!,
          ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE7A0), Color(0xFFE2A322)],
                  ),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66FFE08A),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF5A3208),
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              if (caption.isNotEmpty)
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFFF3D0),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        if (gold != null) ...[
          const SizedBox(width: 6),
          _GoldChip(gold: gold!),
        ],
        if (onToggleTheme != null) ...[
          const SizedBox(width: 6),
          _WoodOrb(
            tooltip: 'Tema',
            icon: Icons.brightness_6_rounded,
            onPressed: onToggleTheme!,
          ),
        ],
        if (onRestart != null) ...[
          const SizedBox(width: 6),
          _WoodOrb(
            tooltip: 'Tekrar',
            icon: Icons.refresh_rounded,
            onPressed: onRestart!,
          ),
        ],
      ],
    );
    final photo = scene;
    if (photo == null) return row;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: sceneHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(photo, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x44000000),
                    Color(0x00000000),
                    Color(0xE61A140C),
                  ],
                  stops: [0, 0.42, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: row,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoldChip extends StatelessWidget {
  const _GoldChip({required this.gold});

  final int gold;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('game-gold-chip'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFD56A),
            Color(0xFFE0961A),
            Color(0xFFB86A08),
          ],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFF8A4E08)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.monetization_on_rounded,
              color: Color(0xFFFFF6D4),
              size: 14,
            ),
            const SizedBox(width: 3),
            Text(
              '${gold}\$',
              key: const ValueKey('game-gold'),
              style: const TextStyle(
                color: Color(0xFFFFF8E8),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.fill,
    required this.onPressed,
    this.size = 40,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color fill;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: color,
        fixedSize: Size(size, size),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
      ),
      icon: Icon(icon, size: size * 0.5),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({
    required this.palette,
    required this.mines,
    required this.clock,
    required this.urgent,
    required this.showClock,
    required this.progress,
  });

  final BoardPalette palette;
  final int mines;
  final String clock;
  final bool urgent;
  final bool showClock;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final clockColor =
        urgent ? const Color(0xFFFFD0C8) : const Color(0xFFFFF3D0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF4A2810),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF8A5A28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            const Icon(Icons.crisis_alert_rounded,
                color: Color(0xFFFFF3D0), size: 14),
            const SizedBox(width: 4),
            Text(
              '$mines',
              style: const TextStyle(
                color: Color(0xFFFFF3D0),
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            if (showClock) ...[
              const SizedBox(width: 10),
              Icon(Icons.timer_rounded, color: clockColor, size: 14),
              const SizedBox(width: 4),
              Text(
                clock,
                style: TextStyle(
                  color: clockColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
            const SizedBox(width: 10),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.board.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      value: progress.clamp(0, 1),
                      backgroundColor: palette.surface,
                      color: const Color(0xFFE2B15A),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuelResult extends StatelessWidget {
  const _DuelResult({required this.palette, required this.title});

  final BoardPalette palette;
  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          title,
          style: TextStyle(
            color: palette.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _DigFlagSwitch extends StatelessWidget {
  const _DigFlagSwitch({
    required this.flagMode,
    required this.onChanged,
  });

  final bool flagMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _WoodOrb(
          actionKey: 'cell-action-dig',
          glyph: '⛏️',
          tooltip: 'Kaz',
          caption: 'Kaz',
          selected: !flagMode,
          onPressed: () => onChanged(false),
        ),
        const SizedBox(width: 14),
        _WoodOrb(
          actionKey: 'cell-action-flag',
          glyph: '🚩',
          tooltip: 'Bayrak',
          caption: 'Bayrak',
          selected: flagMode,
          hot: flagMode,
          onPressed: () => onChanged(true),
        ),
      ],
    );
  }
}

enum _DockAsk { wide, scout, missile }

class _PowerAsk extends StatelessWidget {
  const _PowerAsk({
    required this.kind,
    required this.progress,
    required this.onUse,
    required this.onClose,
  });

  final _DockAsk kind;
  final CampaignProgress progress;
  final VoidCallback onUse;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final title = switch (kind) {
      _DockAsk.wide => PerkOffer.title(PreGamePerk.wideOpening),
      _DockAsk.scout => PerkOffer.title(PreGamePerk.autoScout),
      _DockAsk.missile => PerkOffer.missileTitle,
    };
    final detail = switch (kind) {
      _DockAsk.wide => PerkOffer.detail(PreGamePerk.wideOpening),
      _DockAsk.scout => PerkOffer.detail(PreGamePerk.autoScout),
      _DockAsk.missile => PerkOffer.missileDetail,
    };
    final price = switch (kind) {
      _DockAsk.wide => PerkOffer.price(PreGamePerk.wideOpening),
      _DockAsk.scout => PerkOffer.price(PreGamePerk.autoScout),
      _DockAsk.missile => PerkOffer.missilePrice,
    };
    final stocked = switch (kind) {
      _DockAsk.wide => progress.stockOf(PreGamePerk.wideOpening) > 0,
      _DockAsk.scout => progress.stockOf(PreGamePerk.autoScout) > 0,
      _DockAsk.missile => progress.missiles > 0,
    };
    final affordable = stocked || progress.gold >= price;
    final cost = stocked
        ? 'Stoktan kullanılır'
        : affordable
            ? PerkOffer.money(price)
            : '${PerkOffer.money(price)} · mağazadan altın al';
    return DecoratedBox(
      key: const ValueKey('perk-brief'),
      decoration: BoxDecoration(
        color: const Color(0xF03A1E0C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0D48A)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFFFFE7A0),
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: Color(0xFFFFF3D0),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    cost,
                    style: const TextStyle(
                      color: Color(0xFFE2B15A),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onClose,
              child: const Text(
                'Vazgeç',
                style: TextStyle(color: Color(0xFFFFF3D0)),
              ),
            ),
            FilledButton(
              key: const ValueKey('perk-confirm'),
              onPressed: affordable ? onUse : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE2A322),
                foregroundColor: const Color(0xFF4A2808),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Kullan',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WoodOrb extends StatelessWidget {
  const _WoodOrb({
    super.key,
    this.actionKey,
    this.icon,
    this.glyph,
    this.tooltip,
    this.badge,
    this.selected = false,
    this.hot = false,
    this.enabled = true,
    this.onPressed,
    this.caption,
  });

  final String? actionKey;
  final IconData? icon;
  final String? glyph;
  final String? tooltip;
  final String? badge;
  final bool selected;
  final bool hot;
  final bool enabled;
  final VoidCallback? onPressed;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final face = selected
        ? const [Color(0xFFFFE7A0), Color(0xFFE2A322)]
        : hot
            ? const [Color(0xFFFFB08A), Color(0xFFE25B2A)]
            : const [Color(0xFF8C4E22), Color(0xFF5A2E10)];
    final ink =
        selected || hot ? const Color(0xFF4A2808) : const Color(0xFFFFF3D0);
    return Tooltip(
      message: tooltip ?? '',
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Material(
                    key:
                        actionKey == null ? null : ValueKey<String>(actionKey!),
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: enabled ? onPressed : null,
                      child: Ink(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: face,
                          ),
                          border: Border.all(
                            color: const Color(0xFFF0D48A),
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: glyph != null
                              ? Text(glyph!,
                                  style: const TextStyle(fontSize: 20))
                              : Icon(icon, color: ink, size: 22),
                        ),
                      ),
                    ),
                  ),
                  if (badge != null && badge!.isNotEmpty)
                    Positioned(
                      right: -4,
                      top: -6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE23B32),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: const Color(0xFFFFF6D4)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (caption != null)
              SizedBox(
                width: 72,
                child: Text(
                  caption!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: Color(0xFFFFF3D0),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultPopup extends StatelessWidget {
  const _ResultPopup({
    required this.palette,
    required this.won,
    required this.reason,
    required this.stars,
    required this.clock,
    required this.goldEarned,
    required this.busy,
    required this.onRestart,
    required this.onNext,
    required this.onContinue,
    this.rankNote,
  });

  final BoardPalette palette;
  final bool won;
  final LossReason? reason;
  final int stars;
  final String clock;
  final int goldEarned;
  final String? rankNote;
  final bool busy;
  final VoidCallback? onRestart;
  final VoidCallback? onNext;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      palette: palette,
      won: won,
      reason: reason,
      stars: stars,
      clock: clock,
      goldEarned: goldEarned,
      rankNote: rankNote,
      busy: busy,
      onRestart: onRestart,
      onNext: onNext,
      onContinue: onContinue,
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.palette,
    required this.won,
    required this.reason,
    required this.stars,
    required this.clock,
    required this.goldEarned,
    required this.busy,
    required this.onRestart,
    required this.onNext,
    required this.onContinue,
    this.rankNote,
  });

  final BoardPalette palette;
  final bool won;
  final LossReason? reason;
  final int stars;
  final String clock;
  final int goldEarned;
  final String? rankNote;
  final bool busy;
  final VoidCallback? onRestart;
  final VoidCallback? onNext;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final title = won
        ? 'Temizlendi'
        : reason == LossReason.time
            ? 'Süre doldu'
            : reason == LossReason.wrongFlag
                ? 'Yanlış bayrak'
                : 'Mayına bastınız';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
                palette.surface, won ? palette.star : palette.flag, 0.18)!,
            palette.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (won ? palette.star : palette.flag).withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  won ? Icons.emoji_events_rounded : Icons.flash_on_rounded,
                  color: won ? palette.star : palette.flag,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Icon(
                    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 20,
                    color: i < stars ? palette.star : palette.muted,
                  ),
                const SizedBox(width: 8),
                Text(
                  clock,
                  style: TextStyle(color: palette.muted, fontSize: 13),
                ),
                if (goldEarned > 0) ...[
                  const Spacer(),
                  Text(
                    '+$goldEarned altın',
                    key: const ValueKey('gold-award'),
                    style: TextStyle(
                      color: palette.star,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
            if (won && rankNote != null) ...[
              const SizedBox(height: 8),
              Text(
                rankNote!,
                key: const ValueKey('level-rank-note'),
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (onContinue != null || onRestart != null || onNext != null) ...[
              const SizedBox(height: 10),
              if (onContinue != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('continue-ad'),
                    onPressed: busy ? null : onContinue,
                    icon: const Icon(Icons.ondemand_video_rounded, size: 18),
                    label: Text(
                      busy ? 'Reklam açılıyor…' : 'Reklam izle · Devam',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE2A322),
                      foregroundColor: const Color(0xFF4A2808),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  if (onRestart != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : onRestart,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.ink,
                          side: BorderSide(
                              color: palette.ring.withValues(alpha: 0.6)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Tekrar'),
                      ),
                    ),
                  if (onRestart != null && onNext != null)
                    const SizedBox(width: 8),
                  if (onNext != null)
                    Expanded(
                      child: FilledButton(
                        onPressed: busy ? null : onNext,
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.ring,
                          foregroundColor: const Color(0xFF081018),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          busy ? 'Reklam…' : 'Sonraki',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PowerDock extends StatelessWidget {
  const _PowerDock({
    required this.palette,
    required this.progress,
    required this.wideEnabled,
    required this.wideArmed,
    required this.wideClosed,
    required this.scoutEnabled,
    required this.onWide,
    required this.onScout,
  });

  final BoardPalette palette;
  final CampaignProgress progress;
  final bool wideEnabled;
  final bool wideArmed;
  final bool wideClosed;
  final bool scoutEnabled;
  final VoidCallback onWide;
  final VoidCallback onScout;

  @override
  Widget build(BuildContext context) {
    final wideTitle = wideArmed
        ? '5×5 hazır'
        : wideClosed
            ? 'İlk hamle geçti'
            : 'Geniş Açılış';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PowerButton(
          actionKey: 'perk-dock-wide',
          icon: Icons.open_in_full_rounded,
          title: wideTitle,
          badge: wideArmed ? '' : _shortBadge(PreGamePerk.wideOpening),
          enabled: wideEnabled,
          armed: wideArmed,
          onPressed: onWide,
        ),
        const SizedBox(width: 10),
        _PowerButton(
          actionKey: 'perk-dock-scout',
          icon: Icons.radar_rounded,
          title: 'Mayın Keşfi',
          badge: _shortBadge(PreGamePerk.autoScout),
          enabled: scoutEnabled,
          onPressed: onScout,
        ),
      ],
    );
  }

  String _shortBadge(PreGamePerk perk) {
    final owned = progress.stockOf(perk);
    if (owned > 0) return '$owned';
    return PerkOffer.priceLabel(perk);
  }
}

class _PowerButton extends StatelessWidget {
  const _PowerButton({
    required this.actionKey,
    required this.icon,
    required this.title,
    required this.badge,
    required this.enabled,
    this.armed = false,
    required this.onPressed,
  });

  final String actionKey;
  final IconData icon;
  final String title;
  final String badge;
  final bool enabled;
  final bool armed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: title,
      child: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            FilledButton(
              key: ValueKey(actionKey),
              onPressed: enabled ? onPressed : null,
              style: FilledButton.styleFrom(
                backgroundColor:
                    armed ? const Color(0xFFE2A322) : const Color(0xFF6B3A16),
                foregroundColor: const Color(0xFFFFF3D0),
                disabledBackgroundColor: armed
                    ? const Color(0xFFE2A322)
                    : const Color(0xFF6B3A16).withValues(alpha: 0.45),
                disabledForegroundColor: const Color(0xFFFFF3D0),
                elevation: 0,
                padding: EdgeInsets.zero,
                fixedSize: const Size(52, 52),
                shape: const CircleBorder(
                  side: BorderSide(color: Color(0xFFF0D48A), width: 2),
                ),
              ),
              child: Icon(icon, size: 22),
            ),
            if (badge.isNotEmpty)
              Positioned(
                right: -4,
                top: -6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE23B32),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0xFFFFF6D4)),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MissileBar extends StatelessWidget {
  const _MissileBar({
    required this.palette,
    required this.stock,
    required this.enabled,
    required this.onPressed,
  });

  final BoardPalette palette;
  final int stock;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          FilledButton(
            key: const ValueKey('missile-bar'),
            onPressed: enabled ? onPressed : null,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF6B3A16),
              foregroundColor: const Color(0xFFFFF3D0),
              disabledBackgroundColor:
                  const Color(0xFF6B3A16).withValues(alpha: 0.45),
              disabledForegroundColor: const Color(0xFFFFF3D0),
              elevation: 0,
              padding: EdgeInsets.zero,
              fixedSize: const Size(52, 52),
              shape: const CircleBorder(
                side: BorderSide(color: Color(0xFFF0D48A), width: 2),
              ),
            ),
            child: const Icon(Icons.rocket_launch_rounded, size: 22),
          ),
          Positioned(
            right: -4,
            top: -6,
            child: stock > 0
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE23B32),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFFFFF6D4)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      child: Text(
                        '$stock',
                        key: const ValueKey('missile-stock'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                    ),
                  )
                : const DecoratedBox(
                    key: ValueKey('missile-plus'),
                    decoration: BoxDecoration(
                      color: Color(0xFFE2A322),
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: Color(0xFFFFF6D4)),
                      ),
                    ),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: Icon(
                        Icons.add_rounded,
                        size: 12,
                        color: Color(0xFF4A2808),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

String? _perkLabel(PreGamePerk? perk) {
  return switch (perk) {
    PreGamePerk.wideOpening => PerkOffer.title(PreGamePerk.wideOpening),
    PreGamePerk.autoScout => 'İki mayın işaretli',
    null => null,
  };
}

({String district, String city, String hint})? _levelSpot(int level) {
  for (final region in const SampleCityRepository().loadRegions()) {
    for (final node in region.levels) {
      if (node.levelNumber != level) continue;
      return (
        district: node.districtName,
        city: region.cityName,
        hint: node.landmarkHint,
      );
    }
  }
  return null;
}

String _bossCaption(LevelConfig config) {
  final names = [
    for (final mechanic in config.mechanics) _mechanicName(mechanic),
  ].where((name) => name.isNotEmpty);
  return names.join(' · ');
}

String _mechanicName(BossMechanic mechanic) {
  return switch (mechanic) {
    BossMechanic.none => '',
    BossMechanic.timeAttack => 'Zamana karşı',
    BossMechanic.fogOfWar => 'Sisli vadi',
    BossMechanic.shiftingMines => 'Kararsız zemin',
    BossMechanic.hiddenNumbers => 'Kör sayılar',
    BossMechanic.customShape => 'Özel harita',
  };
}

String _clock(Duration duration) {
  final seconds = duration.inSeconds.clamp(0, 359999);
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}
