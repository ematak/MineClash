/// PRD'deki boss sayılarının tek kaynağı.
abstract final class BossTuning {
  /// Zamana karşı bölümün başlangıç süresi.
  static const int timeAttackStartSeconds = 60;

  /// Bu kadar güvenli kare açılınca süre eklenir.
  static const int timeBonusEveryReveals = 10;

  /// Her bonus diliminde eklenen saniye.
  static const int timeBonusSeconds = 3;

  /// Kararsız zeminde mayının yer değiştirme aralığı.
  static const int shiftingIntervalSeconds = 15;

  /// Sis perdesinde net görülen Chebyshev yarıçapı. 2 → 5×5 alan.
  static const int fogChebyshevRadius = 2;

  /// Kör sayılarda `?` yapılan numaralı kare oranı.
  static const double hiddenNumberFraction = 0.30;
}
