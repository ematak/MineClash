/// Dikdörtgen dışı harita kalıbı.
///
/// Asıl oyun alanı [LevelConfig.activeMask] ile tanımlanır. Bu enum yalnızca
/// üreticinin hangi kalıbı bastığını söyler.
enum MapShape {
  /// Sol kenar ve alt kenardan oluşan L.
  lShape,

  /// Ortası boş çerçeve.
  hollow,

  /// Yatay ve dikey kolları olan artı.
  plus,

  /// Manhattan elması.
  diamond,
}
