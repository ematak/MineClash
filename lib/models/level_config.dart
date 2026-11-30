import 'boss_mechanic.dart';
import 'level_tier.dart';
import 'map_shape.dart';

/// Bir kampanya bölümünün kuralları ve tahta ölçüleri.
class LevelConfig {
  LevelConfig({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.mineCount,
    this.bossMechanic = BossMechanic.none,
    required this.targetTimeSeconds,
    List<List<bool>>? activeMask,
    List<BossMechanic> extraMechanics = const [],
    this.mapShape,
  })  : activeMask = _freezeMask(activeMask),
        extraMechanics = List<BossMechanic>.unmodifiable(extraMechanics) {
    _validate(activeMask);
  }

  final int levelNumber;
  final int rows;
  final int cols;
  final int mineCount;

  /// Birincil boss kuralı. Hibrit bölümlerde bu [BossMechanic.customShape] olur.
  final BossMechanic bossMechanic;

  /// 3 yıldız için üst süre sınırı.
  final int targetTimeSeconds;

  /// `true` oynanabilir kare demektir. `null` ise tahta tam dikdörtgendir.
  final List<List<bool>>? activeMask;

  /// Hibrit bossta birincil kuralın üzerine binen mekanikler.
  final List<BossMechanic> extraMechanics;

  /// [activeMask] hangi kalıptan üretildiyse o; dikdörtgende `null`.
  final MapShape? mapShape;

  bool get isBossLevel => LevelRules.tierOf(levelNumber) == LevelTier.boss;

  bool get isMediumLevel => LevelRules.tierOf(levelNumber) == LevelTier.medium;

  int get playableCellCount {
    final mask = activeMask;
    if (mask == null) return rows * cols;
    var count = 0;
    for (final row in mask) {
      for (final active in row) {
        if (active) count++;
      }
    }
    return count;
  }

  bool isCellActive(int row, int col) {
    if (row < 0 || col < 0 || row >= rows || col >= cols) return false;
    final mask = activeMask;
    if (mask == null) return true;
    return mask[row][col];
  }

  /// Bu bölümde [mechanic] yürürlükte mi.
  bool hasMechanic(BossMechanic mechanic) {
    if (mechanic == BossMechanic.none) {
      return bossMechanic == BossMechanic.none && extraMechanics.isEmpty;
    }
    return bossMechanic == mechanic || extraMechanics.contains(mechanic);
  }

  Iterable<BossMechanic> get mechanics sync* {
    if (bossMechanic != BossMechanic.none) yield bossMechanic;
    yield* extraMechanics;
  }

  void _validate(List<List<bool>>? sourceMask) {
    if (levelNumber < 1) {
      throw ArgumentError.value(
        levelNumber,
        'levelNumber',
        'Bölüm numarası 1 veya daha büyük olmalı.',
      );
    }
    if (rows < 1 || cols < 1) {
      throw ArgumentError('Tahta boyutu geçersiz.');
    }
    if (targetTimeSeconds < 1) {
      throw ArgumentError.value(
        targetTimeSeconds,
        'targetTimeSeconds',
        'Hedef süre pozitif olmalı.',
      );
    }
    if (sourceMask != null) {
      if (sourceMask.length != rows ||
          sourceMask.any((row) => row.length != cols)) {
        throw ArgumentError('activeMask boyutu ${rows}x$cols olmalı.');
      }
    }
    if (playableCellCount < 2) {
      throw ArgumentError('En az 2 oynanabilir kare gerekir.');
    }
    if (mineCount < 1 || mineCount >= playableCellCount) {
      throw ArgumentError(
        'Mayın sayısı 1 ile ${playableCellCount - 1} arasında olmalı.',
      );
    }
    if (bossMechanic == BossMechanic.none && extraMechanics.isNotEmpty) {
      throw ArgumentError('Boss olmayan bölüm ek mekanik taşıyamaz.');
    }
    if (extraMechanics.contains(BossMechanic.none) ||
        extraMechanics.contains(bossMechanic) ||
        extraMechanics.toSet().length != extraMechanics.length) {
      throw ArgumentError('Ek boss mekanikleri tekrarlı veya geçersiz.');
    }
    final usesShape = hasMechanic(BossMechanic.customShape);
    if (usesShape && activeMask == null) {
      throw ArgumentError('customShape için activeMask gerekli.');
    }
    if (mapShape != null && activeMask == null) {
      throw ArgumentError('Harita şekli bir activeMask olmadan kullanılamaz.');
    }
  }

  static List<List<bool>>? _freezeMask(List<List<bool>>? mask) {
    if (mask == null) return null;
    return List<List<bool>>.unmodifiable([
      for (final row in mask) List<bool>.unmodifiable(List<bool>.of(row)),
    ]);
  }

  @override
  String toString() {
    return 'LevelConfig(level: $levelNumber, ${rows}x$cols, mines: $mineCount, '
        'boss: $bossMechanic, extra: $extraMechanics, shape: $mapShape, '
        'target: ${targetTimeSeconds}s)';
  }
}
