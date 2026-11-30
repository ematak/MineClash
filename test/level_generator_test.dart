import 'package:mineclash/mineclash.dart';
import 'package:test/test.dart';

void main() {
  const generator = LevelGenerator();

  test('bölüm 1 tam 7×7, %12 ve bosssuz', () {
    final level = generator.generate(1);

    expect(level.rows, 7);
    expect(level.cols, 7);
    expect(level.mineCount, 6);
    expect(level.targetTimeSeconds, 30);
    expect(level.bossMechanic, BossMechanic.none);
    expect(level.extraMechanics, isEmpty);
    expect(level.activeMask, isNull);
    expect(level.mapShape, isNull);
    expect(level.isBossLevel, isFalse);
    expect(level.hasMechanic(BossMechanic.none), isTrue);
  });

  test('ölçü ve yoğunluk üst sınıra doğru artar, geri düşmez', () {
    var rows = 0;
    var cols = 0;
    var density = 0.0;
    for (var level = 1; level <= 160; level++) {
      final nextRows = DifficultyCurve.rowsFor(level);
      final nextCols = DifficultyCurve.colsFor(level);
      final nextDensity = DifficultyCurve.densityFor(level);
      expect(nextRows, inInclusiveRange(7, 18));
      expect(nextCols, inInclusiveRange(7, 30));
      expect(nextDensity, inInclusiveRange(0.12, 0.24));
      expect(nextRows, greaterThanOrEqualTo(rows));
      expect(nextCols, greaterThanOrEqualTo(cols));
      expect(nextDensity, greaterThanOrEqualTo(density));
      rows = nextRows;
      cols = nextCols;
      density = nextDensity;
    }

    expect(DifficultyCurve.rowsFor(160), DifficultyCurve.maxRows);
    expect(DifficultyCurve.colsFor(160), DifficultyCurve.maxCols);
    expect(DifficultyCurve.densityFor(160), greaterThan(0.23));
    expect(DifficultyCurve.densityFor(160), lessThan(0.24));
  });

  test('mayın sayısı oynanabilir karelerin yoğunluğundan gelir', () {
    for (final levelNumber in [1, 4, 5, 12, 25, 48, 80]) {
      final level = generator.generate(levelNumber);
      expect(level.rows, DifficultyCurve.rowsFor(levelNumber));
      expect(level.cols, DifficultyCurve.colsFor(levelNumber));
      expect(
        level.mineCount,
        DifficultyCurve.mineCountFor(
          playableCells: level.playableCellCount,
          density: LevelGenerator.densityFor(levelNumber),
        ),
      );
      expect(level.mineCount, lessThan(level.playableCellCount));
      expect(
        level.targetTimeSeconds,
        inInclusiveRange(20, 900),
      );
    }
  });

  test('her 10. bölüm boss, ara 5. bölümler orta ve düz', () {
    const bosses = {
      10: BossMechanic.timeAttack,
      20: BossMechanic.fogOfWar,
      30: BossMechanic.shiftingMines,
      40: BossMechanic.hiddenNumbers,
      60: BossMechanic.timeAttack,
      70: BossMechanic.fogOfWar,
      80: BossMechanic.shiftingMines,
      90: BossMechanic.hiddenNumbers,
    };

    for (var level = 1; level <= 90; level++) {
      final config = generator.generate(level);
      if (level % 10 != 0) {
        expect(config.bossMechanic, BossMechanic.none, reason: 'bölüm $level');
        expect(config.extraMechanics, isEmpty, reason: 'bölüm $level');
        expect(config.activeMask, isNull, reason: 'bölüm $level');
        expect(config.isBossLevel, isFalse, reason: 'bölüm $level');
        if (level % 5 == 0) {
          expect(config.isMediumLevel, isTrue, reason: 'bölüm $level');
          expect(
            LevelGenerator.densityFor(level),
            greaterThan(DifficultyCurve.densityFor(level)),
          );
        }
        continue;
      }
      expect(config.isBossLevel, isTrue);
      expect(config.isMediumLevel, isFalse);
      if (level % 50 == 0) continue;
      expect(config.bossMechanic, bosses[level], reason: 'bölüm $level');
      expect(config.extraMechanics, isEmpty, reason: 'bölüm $level');
      expect(config.activeMask, isNull, reason: 'bölüm $level');
    }
  });

  test('50 ve katları hibrit boss ve özel haritadır', () {
    final expectations = {
      50: (
        shape: MapShape.lShape,
        extra: [BossMechanic.fogOfWar, BossMechanic.timeAttack],
      ),
      100: (
        shape: MapShape.hollow,
        extra: [BossMechanic.hiddenNumbers, BossMechanic.shiftingMines],
      ),
      150: (
        shape: MapShape.plus,
        extra: [BossMechanic.timeAttack, BossMechanic.hiddenNumbers],
      ),
      200: (
        shape: MapShape.diamond,
        extra: [BossMechanic.fogOfWar, BossMechanic.shiftingMines],
      ),
    };

    for (final entry in expectations.entries) {
      final level = generator.generate(entry.key);
      expect(level.bossMechanic, BossMechanic.customShape);
      expect(level.mapShape, entry.value.shape);
      expect(level.extraMechanics, entry.value.extra);
      expect(level.hasMechanic(BossMechanic.customShape), isTrue);
      for (final mechanic in entry.value.extra) {
        expect(level.hasMechanic(mechanic), isTrue, reason: '$mechanic');
      }

      final mask = level.activeMask;
      expect(mask, isNotNull);
      expect(mask, hasLength(level.rows));
      expect(mask!.first, hasLength(level.cols));
      expect(_count(mask, true), level.playableCellCount);
      expect(_count(mask, false), greaterThan(0));
      expect(_components(mask), 1, reason: '${entry.value.shape}');
      _expectShape(level);
    }
  });

  test('activeMask dışarıdan değiştirilemez', () {
    final source = [
      [true, true, true],
      [true, false, true],
      [true, true, true],
    ];
    final level = LevelConfig(
      levelNumber: 25,
      rows: 3,
      cols: 3,
      mineCount: 1,
      bossMechanic: BossMechanic.customShape,
      targetTimeSeconds: 30,
      activeMask: source,
      mapShape: MapShape.hollow,
    );

    source[0][0] = false;
    expect(level.isCellActive(0, 0), isTrue);
    expect(level.isCellActive(1, 1), isFalse);
    expect(() => level.activeMask![0][0] = false, throwsUnsupportedError);
  });

  test('geçersiz bölüm ve maske reddedilir', () {
    expect(() => generator.generate(0), throwsArgumentError);
    expect(() => generator.generate(-3), throwsArgumentError);
    expect(
      () => LevelConfig(
        levelNumber: 1,
        rows: 2,
        cols: 2,
        mineCount: 1,
        targetTimeSeconds: 20,
        activeMask: [
          [true, true, true],
          [true, true, true],
        ],
      ),
      throwsArgumentError,
    );
  });
}

int _count(List<List<bool>> mask, bool value) {
  var count = 0;
  for (final row in mask) {
    for (final cell in row) {
      if (cell == value) count++;
    }
  }
  return count;
}

int _components(List<List<bool>> mask) {
  final rows = mask.length;
  final cols = mask.first.length;
  final seen = List.generate(rows, (_) => List.filled(cols, false));
  var count = 0;
  const deltas = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < cols; col++) {
      if (!mask[row][col] || seen[row][col]) continue;
      count++;
      final stack = [(row, col)];
      seen[row][col] = true;
      while (stack.isNotEmpty) {
        final (currentRow, currentCol) = stack.removeLast();
        for (final (dRow, dCol) in deltas) {
          final nextRow = currentRow + dRow;
          final nextCol = currentCol + dCol;
          if (nextRow < 0 ||
              nextCol < 0 ||
              nextRow >= rows ||
              nextCol >= cols) {
            continue;
          }
          if (!mask[nextRow][nextCol] || seen[nextRow][nextCol]) continue;
          seen[nextRow][nextCol] = true;
          stack.add((nextRow, nextCol));
        }
      }
    }
  }
  return count;
}

void _expectShape(LevelConfig level) {
  final mask = level.activeMask!;
  final lastRow = level.rows - 1;
  final lastCol = level.cols - 1;
  final midRow = level.rows ~/ 2;
  final midCol = level.cols ~/ 2;

  switch (level.mapShape) {
    case MapShape.lShape:
      expect(mask[0][0], isTrue);
      expect(mask[0][lastCol], isFalse);
      expect(mask[lastRow][lastCol], isTrue);
    case MapShape.hollow:
      expect(mask[0][0], isTrue);
      expect(mask[midRow][midCol], isFalse);
    case MapShape.plus:
    case MapShape.diamond:
      expect(mask[midRow][midCol], isTrue);
      expect(mask[0][0], isFalse);
    case null:
      fail('hibrit bölümün harita şekli olmalı');
  }
}
