/// Kampanya bölümünün sınıfı.
///
/// Her 10. bölüm boss, onun dışındaki her 5. bölüm orta zorluktur.
enum LevelTier { normal, medium, boss }

/// Zorluk sınıfı ve bölüm geçişinde verilen altın.
abstract final class LevelRules {
  static LevelTier tierOf(int levelNumber) {
    if (levelNumber % 10 == 0) return LevelTier.boss;
    if (levelNumber % 5 == 0) return LevelTier.medium;
    return LevelTier.normal;
  }

  static int goldFor(int levelNumber) {
    return switch (tierOf(levelNumber)) {
      LevelTier.normal => 25,
      LevelTier.medium => 50,
      LevelTier.boss => 100,
    };
  }
}
