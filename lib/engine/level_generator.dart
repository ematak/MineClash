import 'dart:math';

import '../models/boss_mechanic.dart';
import '../models/cell_model.dart';
import '../models/level_config.dart';
import '../models/level_tier.dart';
import '../models/map_shape.dart';
import 'board_geometry.dart';
import 'boss_tuning.dart';
import 'difficulty_curve.dart';

/// Bölüm numarasına göre [LevelConfig] ve mayın yerleşimi üretir.
///
/// Boss takvimi her 10. bölümdedir:
/// * 10, 60, 110… [BossMechanic.timeAttack]
/// * 20, 70, 120… [BossMechanic.fogOfWar]
/// * 30, 80, 130… [BossMechanic.shiftingMines]
/// * 40, 90, 140… [BossMechanic.hiddenNumbers]
/// * 50, 100, 150… [BossMechanic.customShape] ve dönen bir mekanik çifti
///
/// 5, 15, 25… orta zorluktur: boss kuralı yoktur, mayın yoğunluğu artar.
///
/// Hibrit çiftler sırayla sis+süre, kör sayı+kayma, süre+kör sayı,
/// sis+kaymadır. Harita kalıbı da L, çerçeve, artı, elmas diye döner.
class LevelGenerator {
  const LevelGenerator();

  static LevelConfig forLevel(int levelNumber) =>
      const LevelGenerator().generate(levelNumber);

  LevelConfig generate(int levelNumber) {
    if (levelNumber < 1) {
      throw ArgumentError.value(
        levelNumber,
        'levelNumber',
        'Bölüm numarası 1 veya daha büyük olmalı.',
      );
    }

    final assignment = _assignmentFor(levelNumber);
    final rows = DifficultyCurve.rowsFor(levelNumber);
    final cols = DifficultyCurve.colsFor(levelNumber);
    final density = densityFor(levelNumber);
    final mask = assignment.shape == null
        ? null
        : _buildMask(assignment.shape!, rows, cols);
    final playable = mask == null ? rows * cols : _countTrue(mask);
    final mines = DifficultyCurve.mineCountFor(
      playableCells: playable,
      density: density,
    );
    final timeAttack = assignment.primary == BossMechanic.timeAttack ||
        assignment.extra.contains(BossMechanic.timeAttack);

    return LevelConfig(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      mineCount: mines,
      bossMechanic: assignment.primary,
      extraMechanics: assignment.extra,
      targetTimeSeconds: DifficultyCurve.targetSeconds(
        playableCells: playable,
        density: density,
        mineCount: mines,
        timeAttack: timeAttack,
      ),
      activeMask: mask,
      mapShape: assignment.shape,
    );
  }

  /// Mayınsız tahta. [isPlayable], [activeMask] ile aynıdır.
  List<List<CellModel>> createBoard(LevelConfig config) {
    final mask = config.activeMask;
    return List<List<CellModel>>.generate(config.rows, (row) {
      return List<CellModel>.generate(config.cols, (col) {
        final playable = mask == null || mask[row][col];
        return CellModel(row: row, col: col, isPlayable: playable);
      });
    });
  }

  /// İlk tıklama güvenli olacak şekilde mayın dizer.
  ///
  /// Yer varsa tıklanan kare ve oynanabilir komşuları mayın almaz;
  /// böylece ilk açılış boş bir bölgedir. Ardından komşu sayıları yazılır.
  /// Kör sayı bossunda numaralı karelerin bir kısmı `?` olarak işaretlenir.
  void placeMines({
    required LevelConfig config,
    required List<List<CellModel>> board,
    required int safeRow,
    required int safeCol,
    required Random random,
    int safeRadius = 1,
  }) {
    if (safeRow < 0 ||
        safeCol < 0 ||
        safeRow >= board.length ||
        safeCol >= board[safeRow].length) {
      throw ArgumentError('Güvenli kare tahtanın dışında.');
    }
    final safe = board[safeRow][safeCol];
    if (!safe.isPlayable) {
      throw ArgumentError('Güvenli kare oynanabilir değil.');
    }

    for (final row in board) {
      for (final cell in row) {
        cell.isMine = false;
        cell.adjacentMines = 0;
        cell.isNumberHidden = false;
      }
    }

    final flagged = <CellModel>[
      for (final row in board)
        for (final cell in row)
          if (cell.isFlagged) cell,
    ];

    /// [radius] 1 iken 3×3, 2 iken 5×5. Pencere tahta sınırında kesilir.
    Set<CellModel> window(int radius) {
      final zone = <CellModel>{};
      final rowCount = board.length;
      for (var row = safeRow - radius; row <= safeRow + radius; row++) {
        if (row < 0 || row >= rowCount) continue;
        final colCount = board[row].length;
        for (var col = safeCol - radius; col <= safeCol + radius; col++) {
          if (col < 0 || col >= colCount) continue;
          final cell = board[row][col];
          if (!cell.isPlayable) continue;
          zone.add(cell);
        }
      }
      if (zone.isEmpty) zone.add(safe);
      return zone;
    }

    final rings = safeRadius < 1 ? 1 : safeRadius;
    var forbidden = <CellModel>{...window(rings), ...flagged};
    var candidates = _candidates(board, forbidden);
    if (candidates.length < config.mineCount && rings > 1) {
      forbidden = {...window(1), ...flagged};
      candidates = _candidates(board, forbidden);
    }
    if (candidates.length < config.mineCount) {
      forbidden = {safe, ...flagged};
      candidates = _candidates(board, forbidden);
    }
    if (candidates.length < config.mineCount) {
      forbidden = {safe};
      candidates = _candidates(board, forbidden);
    }
    if (candidates.length < config.mineCount) {
      throw StateError('Mayınlar için yeterli kare yok.');
    }

    candidates.shuffle(random);
    for (var i = 0; i < config.mineCount; i++) {
      candidates[i].isMine = true;
    }
    BoardGeometry.recalculateAdjacency(board);

    if (config.hasMechanic(BossMechanic.hiddenNumbers)) {
      _hideNumbers(board, random);
    }
  }

  /// Eğri yoğunluğu. Orta bölümlerde tabanın 0,05 üstü, en fazla 0,30.
  static double densityFor(int levelNumber) {
    final base = DifficultyCurve.densityFor(levelNumber);
    if (LevelRules.tierOf(levelNumber) != LevelTier.medium) return base;
    final raised = base + 0.05;
    if (raised > 0.30) return 0.30;
    return raised;
  }

  _BossAssignment _assignmentFor(int levelNumber) {
    if (levelNumber % 10 != 0) {
      return const _BossAssignment(BossMechanic.none, [], null);
    }

    switch ((levelNumber ~/ 10) % 5) {
      case 1:
        return const _BossAssignment(BossMechanic.timeAttack, [], null);
      case 2:
        return const _BossAssignment(BossMechanic.fogOfWar, [], null);
      case 3:
        return const _BossAssignment(BossMechanic.shiftingMines, [], null);
      case 4:
        return const _BossAssignment(BossMechanic.hiddenNumbers, [], null);
      default:
        final ordinal = (levelNumber ~/ 50) - 1;
        const shapes = [
          MapShape.lShape,
          MapShape.hollow,
          MapShape.plus,
          MapShape.diamond,
        ];
        const pairs = [
          [BossMechanic.fogOfWar, BossMechanic.timeAttack],
          [BossMechanic.hiddenNumbers, BossMechanic.shiftingMines],
          [BossMechanic.timeAttack, BossMechanic.hiddenNumbers],
          [BossMechanic.fogOfWar, BossMechanic.shiftingMines],
        ];
        final index = ordinal % shapes.length;
        return _BossAssignment(
          BossMechanic.customShape,
          pairs[index],
          shapes[index],
        );
    }
  }

  List<List<bool>> _buildMask(MapShape shape, int rows, int cols) {
    final mask = List<List<bool>>.generate(
      rows,
      (_) => List<bool>.filled(cols, false),
    );
    switch (shape) {
      case MapShape.lShape:
        _paintL(mask);
      case MapShape.hollow:
        _paintHollow(mask);
      case MapShape.plus:
        _paintPlus(mask);
      case MapShape.diamond:
        _paintDiamond(mask);
    }

    final playable = _countTrue(mask);
    final ratio = playable / (rows * cols);
    if (playable == 0 ||
        playable == rows * cols ||
        ratio < 0.2 ||
        ratio > 0.9) {
      throw StateError('Harita şekli üretilemedi: $shape ($rows×$cols).');
    }
    return mask;
  }

  void _paintL(List<List<bool>> mask) {
    final rows = mask.length;
    final cols = mask.first.length;
    var colThickness = max(2, (cols * 0.22).round());
    var rowThickness = max(2, (rows * 0.28).round());
    if (colThickness >= cols) colThickness = cols - 1;
    if (rowThickness >= rows) rowThickness = rows - 1;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        mask[row][col] = col < colThickness || row >= rows - rowThickness;
      }
    }
  }

  void _paintHollow(List<List<bool>> mask) {
    final rows = mask.length;
    final cols = mask.first.length;
    var thickness = max(1, (min(rows, cols) * 0.22).round());
    while (thickness > 1 && (thickness * 2 >= rows || thickness * 2 >= cols)) {
      thickness--;
    }

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final onFrame = row < thickness ||
            col < thickness ||
            row >= rows - thickness ||
            col >= cols - thickness;
        mask[row][col] = onFrame;
      }
    }
  }

  void _paintPlus(List<List<bool>> mask) {
    final rows = mask.length;
    final cols = mask.first.length;
    final centerRow = (rows - 1) / 2;
    final centerCol = (cols - 1) / 2;
    final rowBand = max(1.0, rows * 0.16);
    final colBand = max(1.0, cols * 0.16);

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        mask[row][col] = (row - centerRow).abs() <= rowBand ||
            (col - centerCol).abs() <= colBand;
      }
    }
  }

  void _paintDiamond(List<List<bool>> mask) {
    final rows = mask.length;
    final cols = mask.first.length;
    final radiusRow = (rows - 1) / 2;
    final radiusCol = (cols - 1) / 2;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        if (radiusRow == 0 || radiusCol == 0) {
          mask[row][col] = true;
          continue;
        }
        final normalized = (row - radiusRow).abs() / radiusRow +
            (col - radiusCol).abs() / radiusCol;
        mask[row][col] = normalized <= 1;
      }
    }
  }

  List<CellModel> _candidates(
    List<List<CellModel>> board,
    Set<CellModel> forbidden,
  ) {
    return [
      for (final row in board)
        for (final cell in row)
          if (cell.isPlayable && !forbidden.contains(cell)) cell,
    ];
  }

  void _hideNumbers(List<List<CellModel>> board, Random random) {
    final numbered = [
      for (final row in board)
        for (final cell in row)
          if (cell.isPlayable && !cell.isMine && cell.adjacentMines > 0) cell,
    ];
    if (numbered.isEmpty) return;
    numbered.shuffle(random);
    final hideCount = max(
      1,
      (numbered.length * BossTuning.hiddenNumberFraction).round(),
    );
    for (var i = 0; i < hideCount && i < numbered.length; i++) {
      numbered[i].isNumberHidden = true;
    }
  }

  int _countTrue(List<List<bool>> mask) {
    var count = 0;
    for (final row in mask) {
      for (final active in row) {
        if (active) count++;
      }
    }
    return count;
  }
}

class _BossAssignment {
  const _BossAssignment(this.primary, this.extra, this.shape);

  final BossMechanic primary;
  final List<BossMechanic> extra;
  final MapShape? shape;
}
