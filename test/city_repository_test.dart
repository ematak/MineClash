import 'package:mineclash/mineclash.dart';
import 'package:test/test.dart';

void main() {
  const repository = SampleCityRepository();

  test('istanbul ve kapadokya ilçeleri sırayla durur', () {
    final regions = repository.loadRegions();

    expect(regions.map((region) => region.cityName), ['İstanbul', 'Kapadokya']);
    expect(regions.first.themeColorHex, '#1E6F8C');
    expect(regions.last.themeColorHex, '#C4653A');
    expect(regions.first.modifier, RegionModifier.bosphorusWind);
    expect(regions.last.modifier, RegionModifier.hotAirBalloon);
    expect(repository.modifierFor(12), RegionModifier.hotAirBalloon);
    expect(repository.modifierFor(30), isNull);
    expect(
      regions.first.levels.map((node) => node.districtName).take(5),
      ['Kadıköy', 'Moda', 'Beşiktaş', 'Karaköy', 'Galata'],
    );
    expect(
      regions.last.levels.map((node) => node.districtName).take(3),
      ['Ürgüp', 'Göreme', 'Avanos'],
    );
    expect(repository.findLevel(15)!.districtName, 'Uçhisar');
    expect(repository.findLevel(15)!.isBoss, isFalse);
    expect(repository.findLevel(15)!.isMedium, isTrue);
    expect(repository.findLevel(10)!.isBoss, isTrue);
    expect(repository.findLevel(5)!.landmarkHint, 'Kule çevresi');
    expect(repository.findLevel(5)!.isMedium, isTrue);
    expect(repository.findLevel(2)!.isBoss, isFalse);
  });

  test('taze oyunda yalnız kadıköy açıktır', () {
    final fresh = repository.fresh();
    final nodes = [
      for (final region in fresh) ...region.levels,
    ];

    expect(nodes.first.isUnlocked, isTrue);
    expect(nodes.skip(1).every((node) => !node.isUnlocked), isTrue);
    expect(nodes.every((node) => node.starsEarned == 0), isTrue);
  });

  test('kayıtlı yıldızlar aynı ilçe listesine işlenir', () {
    final played = repository.withProgress(
      starsFor: (level) => level == 1
          ? 3
          : level == 5
              ? 2
              : 0,
      isUnlocked: (level) => level <= 6,
    );
    final galata = played.first.levels[4];
    final uskudar = played.first.levels[5];

    expect(galata.districtName, 'Galata');
    expect(galata.starsEarned, 2);
    expect(galata.isUnlocked, isTrue);
    expect(uskudar.isUnlocked, isTrue);
    expect(uskudar.starsEarned, 0);
    expect(played.last.levels.first.isUnlocked, isFalse);
  });
}
