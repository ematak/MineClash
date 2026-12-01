import 'package:mineclash/mineclash.dart';
import 'package:test/test.dart';

void main() {
  const generator = LevelGenerator();

  test('ilk tıklama boş bir bölge açar ve komşulara mayın koymaz', () {
    final board = BoardController(
      config: generator.generate(1),
      seed: 3,
    );

    expect(board.reveal(3, 3), isNot(MoveResult.lostMine));
    final center = board.cellAt(3, 3)!;
    expect(center.isMine, isFalse);
    expect(center.adjacentMines, 0);
    expect(board.revealedLabel(3, 3), '');
    for (final neighbor in BoardGeometry.playableNeighbors(board.board, 3, 3)) {
      expect(neighbor.isMine, isFalse);
    }
    expect(board.cells.where((cell) => cell.isNumberHidden), isEmpty);
    expect(board.cells.where((cell) => cell.isMine).length, 6);
  });

  test('aynı seed ve aynı ilk kare aynı haritayı üretir', () {
    final config = generator.generate(8);
    final left = BoardController(config: config, seed: 42);
    final right = BoardController(config: config, seed: 42);

    left.reveal(2, 3);
    right.reveal(2, 3);

    expect(
      [for (final cell in left.cells) cell.isMine],
      [for (final cell in right.cells) cell.isMine],
    );
    expect(
      [for (final cell in left.cells) cell.adjacentMines],
      [for (final cell in right.cells) cell.adjacentMines],
    );
  });

  test('mayına basmak bölümü bitirir ama diğer mayınları açmaz', () {
    final board = BoardController(config: generator.generate(1), seed: 4);
    board.reveal(0, 0);

    final mine = board.cells.firstWhere((cell) => cell.isMine);
    expect(board.reveal(mine.row, mine.col), MoveResult.lostMine);
    expect(board.lossReason, LossReason.mine);
    expect(board.isOver, isTrue);
    expect(mine.isRevealed, isTrue);
    expect(
      board.cells
          .where((cell) => cell.isMine && !identical(cell, mine))
          .every((cell) => !cell.isRevealed),
      isTrue,
    );
    expect(board.revealedLabel(mine.row, mine.col), '*');
    expect(board.reveal(1, 1), MoveResult.ignored);
    expect(board.stars(), 0);
  });

  test('bayrak açılmayı engeller ve sayaçtan düşer', () {
    final board = _controller(
      mines: {(1, 1)},
      rows: 3,
      cols: 3,
    );

    expect(board.toggleFlag(0, 0), MoveResult.updated);
    expect(board.cellAt(0, 0)!.isFlagged, isTrue);
    expect(board.remainingMines, 0);
    expect(board.reveal(0, 0), MoveResult.ignored);

    expect(board.toggleFlag(0, 0), MoveResult.updated);
    expect(board.cellAt(0, 0)!.isFlagged, isFalse);
    expect(board.remainingMines, 1);
    _revealAllSafe(board);
    expect(board.isWon, isTrue);
  });

  test('yanlış akor mayına basar, doğru akor komşuları açar', () {
    final wrong = _controller(mines: {(1, 1)}, rows: 3, cols: 3);
    wrong.reveal(0, 0);
    wrong.toggleFlag(0, 1);
    expect(wrong.chord(0, 0), MoveResult.lostMine);
    expect(wrong.cellAt(1, 1)!.isRevealed, isTrue);

    final right = _controller(mines: {(1, 1)}, rows: 3, cols: 3);
    right.reveal(0, 0);
    expect(right.chord(0, 0), MoveResult.ignored);
    right.toggleFlag(1, 1);
    expect(right.chord(0, 0), MoveResult.updated);
    expect(right.cellAt(0, 1)!.isRevealed, isTrue);
    expect(right.cellAt(1, 0)!.isRevealed, isTrue);
    expect(right.cellAt(1, 1)!.isRevealed, isFalse);
  });

  test('bayraklı kare sel açılışına katılmaz', () {
    final board = _controller(mines: {(0, 0)}, rows: 3, cols: 3);
    board.toggleFlag(2, 0);
    expect(board.reveal(2, 2), isNot(MoveResult.won));
    expect(board.cellAt(2, 0)!.isRevealed, isFalse);
    expect(board.revealedSafeCount, 7);

    board.toggleFlag(2, 0);
    expect(board.reveal(2, 0), MoveResult.won);
    expect(board.stars(), 3);
  });

  test('yıldızlar süre ve ipucuna göre verilir', () {
    BoardController fresh() => _controller(
          mines: {(1, 1)},
          rows: 3,
          cols: 3,
          targetSeconds: 30,
        );

    final fast = fresh();
    _revealAllSafe(fast);
    expect(fast.stars(), 3);
    expect(fast.stars(hintsUsed: 1), 2);

    final slow = fresh();
    slow.reveal(0, 0);
    slow.tick(const Duration(seconds: 31));
    _revealAllSafe(slow);
    expect(slow.stars(), 1);
    expect(slow.elapsed, const Duration(seconds: 31));
  });

  test('saat ilk hamleden önce ilerlemez', () {
    final board = _controller(
      mines: {(1, 1)},
      rows: 3,
      cols: 3,
      boss: BossMechanic.timeAttack,
    );

    expect(board.timeRemaining, const Duration(seconds: 60));
    expect(board.tick(const Duration(seconds: 30)), MoveResult.ignored);
    expect(board.timeRemaining, const Duration(seconds: 60));
    expect(board.hasStarted, isFalse);
  });

  test('her 10 kare +3 saniye kazandırır, süre bitince kaybedilir', () {
    final mines = <(int, int)>{
      for (var row = 0; row < 5; row += 2)
        for (var col = 0; col < 5; col += 2) (row, col),
    };
    final board = _controller(
      mines: mines,
      rows: 5,
      cols: 5,
      boss: BossMechanic.timeAttack,
      levelNumber: 5,
    );

    final safe = [
      for (final cell in board.cells)
        if (!cell.isMine) cell,
    ];
    for (var i = 0; i < 10; i++) {
      board.reveal(safe[i].row, safe[i].col);
    }

    expect(board.timeRemaining, const Duration(seconds: 63));
    expect(board.cellsUntilTimeBonus, 10);
    expect(board.isOver, isFalse);

    board.tick(const Duration(seconds: 1));
    expect(board.timeRemaining, const Duration(seconds: 62));
    expect(board.tick(const Duration(seconds: 62)), MoveResult.lostTime);
    expect(board.lossReason, LossReason.time);
    expect(board.timeRemaining, Duration.zero);
    expect(board.tick(const Duration(seconds: 1)), MoveResult.ignored);
  });

  test('sis yalnızca son tıklamanın 5×5 çevresini net gösterir', () {
    final board = _controller(
      mines: {(0, 0)},
      rows: 9,
      cols: 9,
      boss: BossMechanic.fogOfWar,
      levelNumber: 10,
    );

    expect(board.isInClearView(8, 5), isTrue);
    board.reveal(8, 8);

    expect(board.isInClearView(8, 8), isTrue);
    expect(board.isInClearView(6, 6), isTrue);
    expect(board.isInClearView(8, 5), isFalse);
    expect(board.cellAt(8, 5)!.isRevealed, isTrue);
    expect(board.revealedLabel(8, 5), '');
  });

  test('kör sayılar rakam yerine soru işareti gösterir', () {
    final board = _controller(
      mines: {(0, 0)},
      rows: 3,
      cols: 3,
      boss: BossMechanic.hiddenNumbers,
      levelNumber: 20,
    );
    final hidden = board.cellAt(0, 1)!;
    expect(hidden.adjacentMines, greaterThan(0));
    hidden.isNumberHidden = true;

    board.reveal(0, 1);
    expect(board.revealedLabel(0, 1), '?');
    expect(hidden.adjacentMines, 1);
  });

  test('bölüm 40 gerçekten bazı sayıları gizler', () {
    final board = BoardController(
      config: generator.generate(40),
      seed: 11,
    );
    board.reveal(0, 0);

    final hidden = board.cells.where((cell) => cell.isNumberHidden);
    expect(hidden, isNotEmpty);
    expect(
      hidden.every((cell) => !cell.isMine && cell.adjacentMines > 0),
      isTrue,
    );
  });

  test('bayraklı mayın yer değiştirmez, diğer mayın 15 saniyede kayar', () {
    final board = _controller(
      mines: {(0, 0), (0, 2), (2, 0), (2, 2)},
      rows: 4,
      cols: 4,
      boss: BossMechanic.shiftingMines,
      levelNumber: 15,
      seed: 9,
    );

    board.reveal(3, 3);
    board.toggleFlag(0, 0);
    final before = _mineSet(board);

    board.tick(const Duration(seconds: 14));
    expect(_mineSet(board), before);
    expect(board.timeUntilMineShift, const Duration(seconds: 1));

    board.tick(const Duration(seconds: 1));
    expect(board.cellAt(0, 0)!.isMine, isTrue);
    expect(board.cellAt(0, 0)!.isFlagged, isTrue);
    expect(_mineSet(board), isNot(before));
    expect(_mineSet(board), hasLength(4));
    expect(board.cellAt(3, 3)!.isMine, isFalse);

    final revealed = {
      for (final cell in board.cells)
        if (cell.isRevealed) (cell.row, cell.col),
    };
    board.tick(const Duration(seconds: 30));
    expect(_mineSet(board), hasLength(4));
    for (final cell in board.cells) {
      if (revealed.contains((cell.row, cell.col))) {
        expect(cell.isMine, isFalse);
      }
    }
  });

  test('özel haritada delik kareler oynanmaz ve mayın almaz', () {
    final config = generator.generate(50);
    final board = BoardController(config: config, seed: 5);
    final hole = board.cells.firstWhere((cell) => !cell.isPlayable);

    expect(board.reveal(hole.row, hole.col), MoveResult.ignored);
    expect(board.hasStarted, isFalse);

    final start = board.cells.firstWhere((cell) => cell.isPlayable);
    board.reveal(start.row, start.col);
    _revealAllSafe(board);

    expect(board.isWon, isTrue);
    expect(
      board.cells.where((cell) => !cell.isPlayable),
      everyElement(
        isA<CellModel>()
            .having((cell) => cell.isMine, 'isMine', isFalse)
            .having((cell) => cell.isRevealed, 'isRevealed', isFalse),
      ),
    );
    expect(
      board.cells.where((cell) => cell.isMine),
      everyElement(
        isA<CellModel>()
            .having((cell) => cell.isPlayable, 'isPlayable', isTrue),
      ),
    );
  });

  test('bölüm 20 sis, bölüm 50 ise şekil + sis + süre kullanır', () {
    final fog = BoardController(config: generator.generate(20), seed: 2);
    expect(fog.config.hasMechanic(BossMechanic.fogOfWar), isTrue);
    expect(fog.timeRemaining, isNull);

    final hybrid = BoardController(config: generator.generate(50), seed: 2);
    expect(hybrid.timeRemaining, const Duration(seconds: 60));
    expect(hybrid.config.mapShape, MapShape.lShape);
    expect(hybrid.isInClearView(0, hybrid.config.cols - 1), isTrue);
  });
}

BoardController _controller({
  required Set<(int, int)> mines,
  required int rows,
  required int cols,
  BossMechanic boss = BossMechanic.none,
  List<BossMechanic> extra = const [],
  int levelNumber = 1,
  int targetSeconds = 30,
  int? seed,
  List<List<bool>>? mask,
}) {
  final config = LevelConfig(
    levelNumber: levelNumber,
    rows: rows,
    cols: cols,
    mineCount: mines.length,
    bossMechanic: boss,
    extraMechanics: extra,
    targetTimeSeconds: targetSeconds,
    activeMask: mask,
    mapShape: mask == null ? null : MapShape.hollow,
  );
  return BoardController(
    config: config,
    board: _grid(rows: rows, cols: cols, mines: mines, mask: mask),
    minesReady: true,
    seed: seed,
  );
}

List<List<CellModel>> _grid({
  required int rows,
  required int cols,
  required Set<(int, int)> mines,
  List<List<bool>>? mask,
}) {
  final board = List.generate(rows, (row) {
    return List.generate(cols, (col) {
      final playable = mask == null || mask[row][col];
      return CellModel(
        row: row,
        col: col,
        isPlayable: playable,
        isMine: playable && mines.contains((row, col)),
      );
    });
  });
  BoardGeometry.recalculateAdjacency(board);
  return board;
}

Set<(int, int)> _mineSet(BoardController board) => {
      for (final cell in board.cells)
        if (cell.isMine) (cell.row, cell.col),
    };

void _revealAllSafe(BoardController board) {
  var guard = 0;
  while (!board.isOver && guard++ < 5000) {
    CellModel? next;
    for (final cell in board.cells) {
      if (cell.isPlayable &&
          !cell.isMine &&
          !cell.isRevealed &&
          !cell.isFlagged) {
        next = cell;
        break;
      }
    }
    if (next == null) fail('Açılacak güvenli kare kalmadı.');
    board.reveal(next.row, next.col);
  }
}
