import 'dart:math' as math;

import 'boss_tuning.dart';

/// Kampanya zorluk eğrisi.
///
/// Bölüm 1 tam 7×7 ve %12 mayınla başlar. İlerleme
/// `1 - e^(-(n-1) / scale)` ile 18×30 ve %24'e yaklaşır; üst sınıra
/// yaklaşık 150. bölümde varılır.
abstract final class DifficultyCurve {
  static const int minRows = 7;
  static const int maxRows = 18;
  static const int minCols = 7;
  static const int maxCols = 30;
  static const double minDensity = 0.12;
  static const double maxDensity = 0.24;

  /// Eğrinin zaman sabiti. Büyüdükçe üst sınıra daha geç ulaşılır.
  static const double scale = 32;

  static double progress(int levelNumber) {
    if (levelNumber <= 1) return 0;
    return 1 - math.exp(-(levelNumber - 1) / scale);
  }

  static int rowsFor(int levelNumber) =>
      _lerpInt(minRows, maxRows, progress(levelNumber));

  static int colsFor(int levelNumber) =>
      _lerpInt(minCols, maxCols, progress(levelNumber));

  static double densityFor(int levelNumber) =>
      minDensity + (maxDensity - minDensity) * progress(levelNumber);

  /// Oynanabilir karelerin yoğunluğundan mayın sayısı.
  ///
  /// İlk tıklamanın boş bir bölge açabilmesi için en fazla 9 kare
  /// mayınsız bırakılır. Ham yoğunluk bunun altındaysa sonuç
  /// `round(playable * density)` ile aynıdır.
  static int mineCountFor({
    required int playableCells,
    required double density,
  }) {
    if (playableCells < 2) {
      throw ArgumentError('En az 2 oynanabilir kare gerekir.');
    }
    final raw = (playableCells * density).round();
    final reserve = math.min(9, playableCells - 1);
    final maxMines = math.max(1, playableCells - reserve);
    return raw.clamp(1, maxMines);
  }

  /// 3 yıldız hedef süresi.
  ///
  /// Zamana karşı bölümlerde süre, 60 sn + açılan kare bonusunun
  /// altında kalacak şekilde ayrıca kısılır.
  static int targetSeconds({
    required int playableCells,
    required double density,
    required int mineCount,
    required bool timeAttack,
  }) {
    final span = maxDensity - minDensity;
    final densityT =
        span == 0 ? 0.0 : ((density - minDensity) / span).clamp(0.0, 1.0);
    final pressure = 0.85 + densityT * 0.45;
    var seconds = (playableCells * 0.72 * pressure).round();
    if (timeAttack) {
      final safeCells = math.max(0, playableCells - mineCount);
      final budget = BossTuning.timeAttackStartSeconds +
          (safeCells ~/ BossTuning.timeBonusEveryReveals) *
              BossTuning.timeBonusSeconds;
      final cap = (budget * 0.72).round();
      if (cap < seconds) seconds = cap;
    }
    if (seconds < 20) return 20;
    if (seconds > 900) return 900;
    return seconds;
  }

  static int _lerpInt(int min, int max, double t) =>
      min + ((max - min) * t).round();
}
