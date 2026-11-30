import '../models/city_region.dart';
import '../models/level_node.dart';
import '../models/region_modifier.dart';

/// Şehir rotalarını veren kaynak.
abstract class CityRegionRepository {
  const CityRegionRepository();

  /// İlçe içeriği. Yıldız ve kilit burada durmaz.
  List<CityRegion> loadRegions();

  LevelNode? findLevel(int levelNumber) {
    for (final region in loadRegions()) {
      for (final node in region.levels) {
        if (node.levelNumber == levelNumber) return node;
      }
    }
    return null;
  }

  /// Bölümün şehrindeki etki. Katalog dışında yoktur.
  RegionModifier? modifierFor(int levelNumber) {
    for (final region in loadRegions()) {
      for (final node in region.levels) {
        if (node.levelNumber == levelNumber) return region.modifier;
      }
    }
    return null;
  }
}

/// İstanbul ve Kapadokya rotası. Her 10. ilçe boss, ara 5. ilçeler ortadır.
class SampleCityRepository extends CityRegionRepository {
  const SampleCityRepository();

  static const istanbulColor = '#1E6F8C';
  static const cappadociaColor = '#C4653A';

  @override
  List<CityRegion> loadRegions() => _catalog;

  /// Taze oyuncu: yalnız ilk ilçe açıktır, yıldız yoktur.
  List<CityRegion> fresh() {
    return withProgress(starsFor: _noStars, isUnlocked: _firstOnly);
  }

  List<CityRegion> withProgress({
    required int Function(int levelNumber) starsFor,
    required bool Function(int levelNumber) isUnlocked,
  }) {
    return [
      for (final region in _catalog)
        region.withProgress(starsFor: starsFor, isUnlocked: isUnlocked),
    ];
  }
}

int _noStars(int levelNumber) => 0;

bool _firstOnly(int levelNumber) => levelNumber == 1;

final List<CityRegion> _catalog = _buildCatalog();

List<CityRegion> _buildCatalog() {
  final regions = List<CityRegion>.unmodifiable([
    CityRegion(
      regionId: 1,
      cityName: 'İstanbul',
      themeColorHex: SampleCityRepository.istanbulColor,
      silhouetteAsset: 'assets/silhouettes/istanbul.svg',
      modifier: RegionModifier.bosphorusWind,
      levels: [
        _node(1, 'Kadıköy', 'İskele kalabalığı'),
        _node(2, 'Moda', 'Sahilde akşam'),
        _node(3, 'Beşiktaş', 'Çarşıdan yükselen ses'),
        _node(4, 'Karaköy', 'Taş rıhtım'),
        _node(5, 'Galata', 'Kule çevresi'),
        _node(6, 'Üsküdar', 'Kız Kulesi\'ne karşı'),
        _node(7, 'Ortaköy', 'Köprünün gölgesi'),
        _node(8, 'Eminönü', 'Baharat çarşısı'),
        _node(9, 'Balat', 'Renkli merdivenler'),
        _node(10, 'Boğaz', 'İki kıyı'),
      ],
    ),
    CityRegion(
      regionId: 2,
      cityName: 'Kapadokya',
      themeColorHex: SampleCityRepository.cappadociaColor,
      silhouetteAsset: 'assets/silhouettes/cappadocia.svg',
      modifier: RegionModifier.hotAirBalloon,
      levels: [
        _node(11, 'Ürgüp', 'Taş evlerin arası'),
        _node(12, 'Göreme', 'Vadiye inen patika'),
        _node(13, 'Avanos', 'Kızılırmak kenarı'),
        _node(14, 'Ortahisar', 'Kayaya oyulmuş kale'),
        _node(15, 'Uçhisar', 'Vadinin tepesi'),
        _node(16, 'Çavuşin', 'Eski köy yolu'),
        _node(17, 'Mustafapaşa', 'Rum evleri'),
        _node(18, 'Ihlara', 'Kanyonun serinliği'),
        _node(19, 'Derinkuyu', 'Yeraltı katları'),
        _node(20, 'Paşabağ', 'Peri bacaları'),
      ],
    ),
  ]);
  _checkRoute(regions);
  return regions;
}

void _checkRoute(List<CityRegion> regions) {
  var expected = 1;
  for (final region in regions) {
    for (final node in region.levels) {
      if (node.levelNumber != expected || node.isBoss != (expected % 10 == 0)) {
        throw StateError('Şehir rotası $expected sırasında kopuk.');
      }
      expected++;
    }
  }
}

LevelNode _node(int level, String district, String hint) {
  return LevelNode(
    levelNumber: level,
    districtName: district,
    landmarkHint: hint,
    isBoss: level % 10 == 0,
  );
}
