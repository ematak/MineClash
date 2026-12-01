/// Bir hamlenin veya zaman adımının sonucu.
enum MoveResult {
  ignored,
  updated,
  won,
  lostMine,
  lostTime,

  /// Mayın patlamadı; imha refleksi halkası bekleniyor.
  defuse,
}

/// Yenilginin nedeni. Oyun sürerken `null`.
enum LossReason { mine, time, wrongFlag }
