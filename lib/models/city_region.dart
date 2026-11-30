import 'level_node.dart';
import 'region_modifier.dart';

/// Bir şehrin bölüm rotası ve görsel kimliği.
class CityRegion {
  CityRegion({
    required this.regionId,
    required this.cityName,
    required this.themeColorHex,
    required this.silhouetteAsset,
    required this.modifier,
    required List<LevelNode> levels,
  }) : levels = List<LevelNode>.unmodifiable(levels) {
    if (regionId < 1) {
      throw ArgumentError.value(
        regionId,
        'regionId',
        'Bölge numarası 1 veya daha büyük olmalı.',
      );
    }
    if (cityName.trim().isEmpty) {
      throw ArgumentError.value(cityName, 'cityName', 'Şehir adı boş olamaz.');
    }
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(themeColorHex)) {
      throw ArgumentError.value(
        themeColorHex,
        'themeColorHex',
        'Renk #RRGGBB biçiminde olmalı.',
      );
    }
    if (silhouetteAsset.trim().isEmpty) {
      throw ArgumentError.value(
        silhouetteAsset,
        'silhouetteAsset',
        'Silüet yolu boş olamaz.',
      );
    }
    if (this.levels.isEmpty) {
      throw ArgumentError.value(
        levels,
        'levels',
        'Şehrin en az bir ilçesi olmalı.',
      );
    }
  }

  final int regionId;
  final String cityName;
  final String themeColorHex;
  final String silhouetteAsset;
  final RegionModifier modifier;
  final List<LevelNode> levels;

  /// Kayıtlı yıldız ve kilit bilgisini aynı ilçe listesine işler.
  CityRegion withProgress({
    required int Function(int levelNumber) starsFor,
    required bool Function(int levelNumber) isUnlocked,
  }) {
    return CityRegion(
      regionId: regionId,
      cityName: cityName,
      themeColorHex: themeColorHex,
      silhouetteAsset: silhouetteAsset,
      modifier: modifier,
      levels: [
        for (final node in levels)
          node.copyWith(
            starsEarned: _boundedStars(starsFor(node.levelNumber)),
            isUnlocked: isUnlocked(node.levelNumber),
          ),
      ],
    );
  }
}

int _boundedStars(int stars) {
  if (stars < 0) return 0;
  if (stars > 3) return 3;
  return stars;
}
