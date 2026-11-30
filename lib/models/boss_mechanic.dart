/// Bölüm sonu meydan okuma kuralı.
///
/// PRD veri modelindeki değerlere, bölüm 15'te tanımlanan
/// [shiftingMines] eklenmiştir. Hibrit bosslarda birden fazla mekanik
/// aynı anda açılabilir; asıl alan [LevelConfig.bossMechanic], ekler
/// [LevelConfig.extraMechanics] içindedir.
enum BossMechanic {
  none,
  timeAttack,
  fogOfWar,
  shiftingMines,
  hiddenNumbers,
  customShape,
}
