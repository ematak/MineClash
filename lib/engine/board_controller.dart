import 'dart:math';

import '../models/boss_mechanic.dart';
import '../models/cell_model.dart';
import '../models/level_config.dart';
import '../models/move_result.dart';
import '../models/pre_game_perk.dart';
import '../models/region_modifier.dart';
import 'board_geometry.dart';
import 'boss_tuning.dart';
import 'level_generator.dart';

/// Mayın tarlası tahtasının kuralları.
///
/// Mayınlar ilk açılışta dizilir. Aynı [seed] ve aynı ilk kare, çok oyunculu
/// düello için aynı haritayı üretir. Arayüz her karede [tick] çağırır;
/// yıldız süresi, zamana karşı sayaç ve kayan mayın bu adımdan yürür.
class BoardController {
  BoardController({
    required this.config,
    List<List<CellModel>>? board,
    bool minesReady = false,
    int? seed,
    Random? random,
    LevelGenerator? generator,
  })  : _generator = generator ?? const LevelGenerator(),
        _random = random ?? Random(seed ?? config.levelNumber) {
    if (board == null) {
      if (minesReady) {
        throw ArgumentError('Hazır mayınlı tahta verilmedi.');
      }
      _board = _generator.createBoard(config);
    } else {
      _validateBoard(board);
      _board = board;
    }
    _minesReady = minesReady;
    if (minesReady && _countMines() != config.mineCount) {
      throw ArgumentError(
        'Tahtadaki mayın sayısı config.mineCount ile aynı olmalı.',
      );
    }
    _syncFromBoard();
  }

  final LevelConfig config;

  final LevelGenerator _generator;
  final Random _random;
  late final List<List<CellModel>> _board;

  bool _minesReady = false;
  bool _started = false;
  bool _won = false;
  LossReason? _lossReason;
  int _revealedSafe = 0;
  int _flagCount = 0;
  int _bustedCount = 0;
  int _revealCredit = 0;
  int? _lastRow;
  int? _lastCol;
  Duration _elapsed = Duration.zero;
  Duration _timeRemaining = Duration(
    seconds: BossTuning.timeAttackStartSeconds,
  );
  Duration _shiftBank = Duration.zero;
  Duration _comboIdle = Duration.zero;
  bool _hasUsedDefuse = false;
  bool _scoutOnDeal = false;
  int _scoutPending = 0;
  int _safeRadius = 1;
  final List<(int, int)> _discoveries = [];

  /// Kampanyada açıksa ilk mayın patlamaz, imha halkası beklenir.
  bool offerDefuse = false;

  /// Şehir etkisi. Düelloda boş bırakılır; iki saat ayrı eser.
  RegionModifier? regionModifier;

  PreGamePerk? perk;
  int combo = 0;
  int comboPoints = 0;

  /// Açılıştan hemen önce arayüz 2 yazarsa kombo puanı ikiye katlanır.
  int comboFactor = 1;
  Duration comboWindow = const Duration(seconds: 2);

  (int, int)? pendingDefuse;

  bool get hasUsedDefuse => _hasUsedDefuse;

  List<List<CellModel>> get board => _board;

  Iterable<CellModel> get cells sync* {
    for (final row in _board) {
      yield* row;
    }
  }

  CellModel? cellAt(int row, int col) {
    if (row < 0 || col < 0 || row >= config.rows || col >= config.cols) {
      return null;
    }
    return _board[row][col];
  }

  bool get hasStarted => _started;
  bool get isWon => _won;
  bool get isLost => _lossReason != null;
  bool get isOver => _won || _lossReason != null;

  /// Mayınlar dizildiyse satın alınan özellik artık bağlanamaz.
  bool get layoutReady => _minesReady;

  /// Mayınlar henüz dizilmediyse oyuncu ilk hamlesini yapmamıştır.
  bool get isFirstClick => !_minesReady && !isOver;

  /// İlk açılış 5×5 güvenli pencere kullanacak.
  bool get wideOpeningReady => _safeRadius >= 2;

  /// Henüz bayraklanmamış gizli mayın. Tahta kurulmadıysa bölümün mayın sayısı.
  int get scoutableMines {
    if (!_minesReady) return config.mineCount;
    var count = 0;
    for (final cell in cells) {
      if (cell.isMine && !cell.isFlagged && !cell.isRevealed) count++;
    }
    return count;
  }

  LossReason? get lossReason => _lossReason;

  Duration get elapsed => _elapsed;

  /// Zamana karşı yoksa `null`.
  Duration? get timeRemaining => _timeAttack ? _timeRemaining : null;

  int get flagCount => _flagCount;
  int get remainingMines => config.mineCount - _flagCount - _bustedCount;

  /// Son füzenin düştüğü kare. Tahta dalgası buradan yayılır.
  (int, int)? missileAt;
  int get revealedSafeCount => _revealedSafe;
  int get totalSafeCount => config.playableCellCount - config.mineCount;

  double get clearProgress {
    final total = totalSafeCount;
    if (total <= 0) return 0;
    return _revealedSafe / total;
  }

  /// Sonraki +3 saniyelik dilime kalan açılış. Mekanik yoksa 0.
  int get cellsUntilTimeBonus {
    if (!_timeAttack) return 0;
    return BossTuning.timeBonusEveryReveals - _revealCredit;
  }

  /// Sonraki mayın kaymasına kalan süre. Mekanik yoksa `null`.
  Duration? get timeUntilMineShift {
    if (!_shifting) return null;
    final interval = Duration(seconds: BossTuning.shiftingIntervalSeconds);
    final left = interval - _shiftBank;
    return left.isNegative ? Duration.zero : left;
  }

  bool get _timeAttack => config.hasMechanic(BossMechanic.timeAttack);
  bool get _fog => config.hasMechanic(BossMechanic.fogOfWar);
  bool get _shifting => config.hasMechanic(BossMechanic.shiftingMines);

  /// Düello tahtasını ortak seed ve ortak güvenli kareyle kurar.
  ///
  /// İki oyuncu aynı seed ve aynı [safeRow], [safeCol] ile çağırırsa
  /// mayınlar birebir aynı yere düşer. Saat ilk hamleye kadar işlemez.
  void shareLayout({required int safeRow, required int safeCol}) {
    if (_minesReady || isOver) return;
    _generator.placeMines(
      config: config,
      board: _board,
      safeRow: safeRow,
      safeCol: safeCol,
      random: _random,
    );
    _minesReady = true;
  }

  /// İlk hamleden önce 5×5 güvenli açılışı bağlar.
  bool armWideOpening() {
    if (isOver || _minesReady || _safeRadius >= 2) return false;
    _safeRadius = 2;
    return true;
  }

  /// Ortaya en yakın kareden 5×5 güvenli alanı kendisi açar.
  MoveResult openWideStart() {
    if (isOver || !isFirstClick) return MoveResult.ignored;
    _safeRadius = 2;
    final at = _openingCell();
    if (at == null) {
      _safeRadius = 1;
      return MoveResult.ignored;
    }
    final result = reveal(at.$1, at.$2);
    if (result == MoveResult.lostMine || result == MoveResult.defuse) {
      return result;
    }
    for (var row = at.$1 - 2; row <= at.$1 + 2; row++) {
      for (var col = at.$2 - 2; col <= at.$2 + 2; col++) {
        final cell = cellAt(row, col);
        if (cell == null ||
            !cell.isPlayable ||
            cell.isRevealed ||
            cell.isFlagged ||
            cell.isMine) {
          continue;
        }
        cell.isRevealed = true;
        _revealedSafe++;
      }
    }
    if (_lossReason == null && _revealedSafe >= totalSafeCount) {
      _won = true;
      return MoveResult.won;
    }
    return result == MoveResult.ignored ? MoveResult.updated : result;
  }

  /// Mayınları ortaya göre dizer. Kare açmaz. Kurulmuşsa bekleyen keşfi uygular.
  bool dealOpening() {
    if (isOver) return false;
    if (_minesReady) return true;
    final at = _openingCell();
    if (at == null) return false;
    _generator.placeMines(
      config: config,
      board: _board,
      safeRow: at.$1,
      safeCol: at.$2,
      random: _random,
      safeRadius: _safeRadius,
    );
    _minesReady = true;
    final scout = (_scoutOnDeal ? 2 : 0) + _scoutPending;
    _scoutOnDeal = false;
    _scoutPending = 0;
    if (scout > 0) _flagRandomMines(scout);
    return true;
  }

  (int, int)? _openingCell() {
    final midRow = config.rows ~/ 2;
    final midCol = config.cols ~/ 2;
    CellModel? best;
    var bestDist = 1 << 30;
    for (final cell in cells) {
      if (!cell.isPlayable || cell.isRevealed || cell.isFlagged) continue;
      final dist = (cell.row - midRow).abs() + (cell.col - midCol).abs();
      if (dist >= bestDist) continue;
      best = cell;
      bestDist = dist;
    }
    if (best == null) return null;
    return (best.row, best.col);
  }

  /// En fazla [count] gizli mayını bayraklar.
  ///
  /// Tahta henüz kurulmadıysa keşif ilk hamleye saklanır ve o an uygulanır.
  /// Bayraklanacak mayın [count] değerinden azsa kalan kadarını işaretler.
  int discoverMines({int count = 2}) {
    if (isOver || count <= 0) return 0;
    if (!_minesReady) {
      _scoutPending += count;
      return count;
    }
    return _flagRandomMines(count).length;
  }

  /// Keşifte yeni bayraklanan kareler. Okuyunca liste temizlenir.
  List<(int, int)> takeDiscoveries() {
    if (_discoveries.isEmpty) return const [];
    final found = List<(int, int)>.from(_discoveries);
    _discoveries.clear();
    return found;
  }

  /// Boss pasifini ilk mayın diziliminden önce işler.
  void armPerk(PreGamePerk choice) {
    if (isOver || _minesReady || perk != null) return;
    perk = choice;
    switch (choice) {
      case PreGamePerk.wideOpening:
        _safeRadius = 2;
      case PreGamePerk.autoScout:
        _scoutOnDeal = true;
    }
  }

  /// Halka doğru aralıkta durduysa mayını bayraklar. Aksi halde oyun biter.
  MoveResult settleDefuse(int row, int col, {required bool saved}) {
    final pending = pendingDefuse;
    if (pending == null || pending.$1 != row || pending.$2 != col) {
      return MoveResult.ignored;
    }
    final cell = cellAt(row, col);
    pendingDefuse = null;
    _hasUsedDefuse = true;
    if (cell == null || !cell.isMine) return MoveResult.ignored;
    if (saved) {
      cell.isFlagged = true;
      cell.isDefused = true;
      _flagCount++;
      return MoveResult.updated;
    }
    _noteClick(row, col);
    _explode(cell);
    return MoveResult.lostMine;
  }

  /// Henüz bayraklanmamış bir mayının yeri. Tahta kurulmadıysa `null`.
  (int, int)? aimMineMissile() {
    final target = _missileTarget();
    if (target == null) return null;
    return (target.row, target.col);
  }

  /// [row] ve [col] hâlâ açık bir mayınsa onu imha eder.
  ///
  /// Kare krater olur ve sayaçtan düşer. Sekiz komşudan güvenli olanlar
  /// açılır; boşsa sel devam eder. Komşu mayınlar bayraklanır, patlamaz.
  MoveResult deployMineMissile(int row, int col) {
    if (isOver || pendingDefuse != null || !_minesReady) {
      return MoveResult.ignored;
    }
    final target = cellAt(row, col);
    if (target == null ||
        !target.isPlayable ||
        !target.isMine ||
        target.isRevealed ||
        target.isFlagged) {
      return MoveResult.ignored;
    }

    target.isRevealed = true;
    target.isBusted = true;
    _bustedCount++;
    missileAt = (row, col);
    _noteClick(row, col);

    final neighbors = BoardGeometry.playableNeighbors(_board, row, col);
    for (final neighbor in neighbors) {
      if (!neighbor.isMine || neighbor.isRevealed || neighbor.isFlagged) {
        continue;
      }
      neighbor.isFlagged = true;
      _flagCount++;
    }

    var won = false;
    for (final neighbor in neighbors) {
      if (neighbor.isMine || neighbor.isRevealed || neighbor.isFlagged) {
        continue;
      }
      final result = _revealFrom(neighbor);
      if (result == MoveResult.won) won = true;
    }
    if (won || _won) return MoveResult.won;
    return MoveResult.updated;
  }

  CellModel? _missileTarget() {
    if (isOver || pendingDefuse != null || !_minesReady) return null;
    final openMines = [
      for (final cell in cells)
        if (cell.isPlayable &&
            cell.isMine &&
            !cell.isRevealed &&
            !cell.isFlagged)
          cell,
    ];
    if (openMines.isEmpty) return null;
    openMines.shuffle(_random);
    return openMines.first;
  }

  /// Kapalı kareyi açar. İlk açılış mayınları dizer ve saati başlatır.
  MoveResult reveal(int row, int col) {
    if (isOver || pendingDefuse != null) return MoveResult.ignored;
    final cell = cellAt(row, col);
    if (cell == null || !cell.isPlayable || cell.isRevealed || cell.isFlagged) {
      return MoveResult.ignored;
    }

    if (!_minesReady) {
      _generator.placeMines(
        config: config,
        board: _board,
        safeRow: row,
        safeCol: col,
        random: _random,
        safeRadius: _safeRadius,
      );
      _minesReady = true;
      final scout = (_scoutOnDeal ? 2 : 0) + _scoutPending;
      _scoutOnDeal = false;
      _scoutPending = 0;
      if (scout > 0) _flagRandomMines(scout);
    }

    _startClock();
    _noteClick(row, col);
    return _revealFrom(cell);
  }

  /// Bayrak koyar veya kaldırır. İlk bayrak da oyun saatini başlatır.
  ///
  /// [loseOnWrong] açıksa (düello) mayın olmayan kareye bayrak koyunca yanarsın.
  MoveResult toggleFlag(int row, int col, {bool loseOnWrong = false}) {
    if (isOver || pendingDefuse != null) return MoveResult.ignored;
    final cell = cellAt(row, col);
    if (cell == null || !cell.isPlayable || cell.isRevealed) {
      return MoveResult.ignored;
    }

    _startClock();
    final placing = !cell.isFlagged;
    if (placing && loseOnWrong && _minesReady && !cell.isMine) {
      _noteClick(row, col);
      _explode(cell);
      _lossReason = LossReason.wrongFlag;
      return MoveResult.lostMine;
    }
    cell.isFlagged = !cell.isFlagged;
    _flagCount += cell.isFlagged ? 1 : -1;
    return MoveResult.updated;
  }

  /// Rakamın çevresindeki bayrak sayısı rakama eşitse kapalı komşuları açar.
  MoveResult chord(int row, int col) {
    if (isOver || pendingDefuse != null) return MoveResult.ignored;
    final cell = cellAt(row, col);
    if (cell == null ||
        !cell.isPlayable ||
        !cell.isRevealed ||
        cell.isMine ||
        cell.adjacentMines <= 0) {
      return MoveResult.ignored;
    }

    final neighbors = BoardGeometry.playableNeighbors(_board, row, col);
    final resolved = neighbors
        .where((neighbor) => neighbor.isFlagged || neighbor.isBusted)
        .length;
    if (resolved != cell.adjacentMines) return MoveResult.ignored;

    final targets = neighbors
        .where((neighbor) => !neighbor.isRevealed && !neighbor.isFlagged)
        .toList();
    if (targets.isEmpty) return MoveResult.ignored;

    _noteClick(row, col);
    var hitMine = false;
    for (final target in targets) {
      final result = _revealFrom(target);
      if (result == MoveResult.defuse) return MoveResult.defuse;
      if (result == MoveResult.lostMine) hitMine = true;
    }
    if (hitMine) return MoveResult.lostMine;
    if (_won) return MoveResult.won;
    return MoveResult.updated;
  }

  /// Kareler arası süreyi işler. Oyun başlamadan ve bitince etkisizdir.
  ///
  /// Zamana karşı bölümde süre biterse kayma, bitiş anından sonrasına
  /// taşınmaz.
  MoveResult tick(Duration delta) {
    if (delta <= Duration.zero ||
        isOver ||
        !_started ||
        pendingDefuse != null) {
      return MoveResult.ignored;
    }

    if (_timeAttack && delta >= _timeRemaining) {
      _elapsed += _timeRemaining;
      _applyShift(_timeRemaining);
      _timeRemaining = Duration.zero;
      _lossReason = LossReason.time;
      _won = false;
      return MoveResult.lostTime;
    }

    _elapsed += delta;
    _comboIdle += delta;
    _applyShift(delta);
    if (_timeAttack) _timeRemaining -= delta;
    return MoveResult.updated;
  }

  /// Sis yokken her kare net görünür. İlk tıklamadan önce de tahta açıktır.
  bool isInClearView(int row, int col) {
    if (!_fog || _lastRow == null || _lastCol == null) return true;
    final distanceRow = (row - _lastRow!).abs();
    final distanceCol = (col - _lastCol!).abs();
    return distanceRow <= BossTuning.fogChebyshevRadius &&
        distanceCol <= BossTuning.fogChebyshevRadius;
  }

  /// Kapalı karede `null`. Boş kare `''`, gizli sayı `?`, mayın `*`.
  String? revealedLabel(int row, int col) {
    final cell = cellAt(row, col);
    if (cell == null || !cell.isPlayable || !cell.isRevealed) return null;
    if (cell.isMine) return '*';
    if (cell.adjacentMines <= 0) return '';
    if (cell.isNumberHidden) return '?';
    return cell.adjacentMines.toString();
  }

  /// 1: bitir. 2: hedef sürenin altında. 3: sürenin altında ve ipucusuz.
  int stars({int hintsUsed = 0}) {
    if (!_won) return 0;
    final inTime = _elapsed <= Duration(seconds: config.targetTimeSeconds);
    if (!inTime) return 1;
    if (hintsUsed <= 0) return 3;
    return 2;
  }

  MoveResult _revealFrom(CellModel start, {bool chain = true}) {
    if (start.isMine) {
      if (offerDefuse && !_hasUsedDefuse && chain) {
        pendingDefuse = (start.row, start.col);
        return MoveResult.defuse;
      }
      _explode(start);
      return MoveResult.lostMine;
    }

    var newly = 0;
    final stack = <CellModel>[start];
    while (stack.isNotEmpty) {
      final cell = stack.removeLast();
      if (!cell.isPlayable ||
          cell.isRevealed ||
          cell.isFlagged ||
          cell.isMine) {
        continue;
      }
      cell.isRevealed = true;
      newly++;
      if (cell.adjacentMines == 0) {
        stack.addAll(
            BoardGeometry.playableNeighbors(_board, cell.row, cell.col));
      }
    }

    _revealedSafe += newly;
    _grantTimeBonus(newly);
    if (chain) _scoreChain(newly);
    if (_lossReason == null && _revealedSafe >= totalSafeCount) {
      _won = true;
      return MoveResult.won;
    }
    return MoveResult.updated;
  }

  void _scoreChain(int newly) {
    if (newly <= 0) return;
    if (_comboIdle > comboWindow) combo = 0;
    combo += 1;
    var factor = comboFactor;
    if (factor < 1) factor = 1;
    if (factor > 2) factor = 2;
    comboPoints += combo * newly * factor;
    comboFactor = 1;
    _comboIdle = Duration.zero;
  }

  List<(int, int)> _flagRandomMines(int count) {
    final mines = [
      for (final cell in cells)
        if (cell.isMine && !cell.isFlagged && !cell.isRevealed) cell,
    ];
    mines.shuffle(_random);
    final take = count < mines.length ? count : mines.length;
    final marked = <(int, int)>[];
    for (var i = 0; i < take; i++) {
      mines[i].isFlagged = true;
      _flagCount++;
      final at = (mines[i].row, mines[i].col);
      marked.add(at);
      _discoveries.add(at);
    }
    return marked;
  }

  void _explode(CellModel hit) {
    hit.isRevealed = true;
    for (final cell in cells) {
      if (cell.isMine) cell.isRevealed = true;
    }
    _won = false;
    _lossReason = LossReason.mine;
  }

  /// Mayına bastıktan sonra reklamla devam. Vurulan mayın krater olur.
  bool reviveFromMine() {
    if (_lossReason != LossReason.mine) return false;
    final row = _lastRow;
    final col = _lastCol;
    if (row == null || col == null) return false;
    final hit = cellAt(row, col);
    if (hit == null || !hit.isMine) return false;

    for (final cell in cells) {
      if (!cell.isMine || identical(cell, hit) || cell.isBusted) continue;
      cell.isRevealed = false;
    }
    if (!hit.isBusted) {
      hit.isBusted = true;
      _bustedCount++;
    }
    hit.isRevealed = true;
    hit.isFlagged = false;
    _lossReason = null;
    _won = false;
    if (_revealedSafe >= totalSafeCount) _won = true;
    return true;
  }

  void _grantTimeBonus(int newlyRevealed) {
    if (!_timeAttack || newlyRevealed <= 0) return;
    _revealCredit += newlyRevealed;
    final bonuses = _revealCredit ~/ BossTuning.timeBonusEveryReveals;
    _revealCredit %= BossTuning.timeBonusEveryReveals;
    if (bonuses > 0) {
      _timeRemaining +=
          Duration(seconds: BossTuning.timeBonusSeconds * bonuses);
    }
  }

  void _applyShift(Duration delta) {
    if (!_shifting || !_minesReady || delta <= Duration.zero) return;
    _shiftBank += delta;
    final interval = Duration(seconds: BossTuning.shiftingIntervalSeconds);
    while (_shiftBank >= interval) {
      _shiftBank -= interval;
      _shiftOneMine();
    }
  }

  void _shiftOneMine() {
    final sources = <CellModel>[
      for (final cell in cells)
        if (cell.isPlayable &&
            cell.isMine &&
            !cell.isRevealed &&
            !cell.isFlagged)
          cell,
    ];
    final destinations = <CellModel>[
      for (final cell in cells)
        if (cell.isPlayable &&
            !cell.isMine &&
            !cell.isRevealed &&
            !cell.isFlagged)
          cell,
    ];
    if (sources.isEmpty || destinations.isEmpty) return;

    final source = sources[_random.nextInt(sources.length)];
    final destination = destinations[_random.nextInt(destinations.length)];
    source.isMine = false;
    destination.isMine = true;
    BoardGeometry.recalculateAdjacency(_board);
    _clearHiddenBlanks();
  }

  void _clearHiddenBlanks() {
    if (!config.hasMechanic(BossMechanic.hiddenNumbers)) return;
    for (final cell in cells) {
      if (cell.adjacentMines <= 0) cell.isNumberHidden = false;
    }
  }

  void _startClock() {
    _started = true;
  }

  void _noteClick(int row, int col) {
    _lastRow = row;
    _lastCol = col;
  }

  void _syncFromBoard() {
    if (!_minesReady) return;
    for (final cell in cells) {
      if (cell.isFlagged) _flagCount++;
      if (cell.isBusted) _bustedCount++;
      if (!cell.isRevealed) continue;
      if (cell.isMine && !cell.isBusted) {
        _lossReason = LossReason.mine;
      } else if (cell.isSafe) {
        _revealedSafe++;
      }
    }
    if (_lossReason == null && _revealedSafe >= totalSafeCount) {
      _won = true;
    }
  }

  int _countMines() {
    var count = 0;
    for (final cell in cells) {
      if (cell.isMine) count++;
    }
    return count;
  }

  void _validateBoard(List<List<CellModel>> board) {
    if (board.length != config.rows ||
        board.any((row) => row.length != config.cols)) {
      throw ArgumentError('Tahta boyutu config ile aynı olmalı.');
    }
    for (var row = 0; row < config.rows; row++) {
      for (var col = 0; col < config.cols; col++) {
        final cell = board[row][col];
        if (cell.row != row || cell.col != col) {
          throw ArgumentError('Hücre koordinatı (${cell.row}, ${cell.col}) '
              'konumu ($row, $col) ile uyuşmuyor.');
        }
        if (cell.isPlayable != config.isCellActive(row, col)) {
          throw ArgumentError(
            'Hücre ($row, $col) activeMask ile uyuşmuyor.',
          );
        }
      }
    }
  }
}
