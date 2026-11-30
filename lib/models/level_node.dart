/// Şehir haritasındaki bir ilçe düğümü.
class LevelNode {
  LevelNode({
    required this.levelNumber,
    required this.districtName,
    required this.landmarkHint,
    required this.isBoss,
    this.starsEarned = 0,
    this.isUnlocked = false,
  }) {
    if (levelNumber < 1) {
      throw ArgumentError.value(
        levelNumber,
        'levelNumber',
        'Bölüm numarası 1 veya daha büyük olmalı.',
      );
    }
    if (districtName.trim().isEmpty) {
      throw ArgumentError.value(
        districtName,
        'districtName',
        'İlçe adı boş olamaz.',
      );
    }
    if (landmarkHint.trim().isEmpty) {
      throw ArgumentError.value(
        landmarkHint,
        'landmarkHint',
        'Atmosfer satırı boş olamaz.',
      );
    }
    if (starsEarned < 0 || starsEarned > 3) {
      throw ArgumentError.value(
        starsEarned,
        'starsEarned',
        'Yıldız 0 ile 3 arasında olmalı.',
      );
    }
  }

  final int levelNumber;
  final String districtName;
  final String landmarkHint;
  final bool isBoss;
  final int starsEarned;
  final bool isUnlocked;

  bool get isMedium => !isBoss && levelNumber % 5 == 0;

  LevelNode copyWith({int? starsEarned, bool? isUnlocked}) {
    return LevelNode(
      levelNumber: levelNumber,
      districtName: districtName,
      landmarkHint: landmarkHint,
      isBoss: isBoss,
      starsEarned: starsEarned ?? this.starsEarned,
      isUnlocked: isUnlocked ?? this.isUnlocked,
    );
  }
}
