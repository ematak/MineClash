/// Semt bölümünün yer görseli. Katalogda yoksa oyun ekranı yazıyla kalır.
class PlaceScenes {
  const PlaceScenes._();

  static String? forName(String? name) {
    if (name == null) return null;
    return _assets[name];
  }

  static const _assets = <String, String>{
    'Kadıköy': 'assets/places/kadikoy.jpg',
    'Moda': 'assets/places/moda.jpg',
    'Beşiktaş': 'assets/places/besiktas.jpg',
    'Karaköy': 'assets/places/karakoy.jpg',
    'Galata': 'assets/places/galata.jpg',
    'Üsküdar': 'assets/places/uskudar.jpg',
    'Ortaköy': 'assets/places/ortakoy.jpg',
    'Eminönü': 'assets/places/eminonu.jpg',
    'Balat': 'assets/places/balat.jpg',
    'Boğaz': 'assets/places/bogaz.jpg',
    'Ürgüp': 'assets/places/urgup.jpg',
    'Göreme': 'assets/places/goreme.jpg',
    'Avanos': 'assets/places/avanos.jpg',
    'Ortahisar': 'assets/places/ortahisar.jpg',
    'Uçhisar': 'assets/places/uchisar.jpg',
    'Çavuşin': 'assets/places/cavusin.jpg',
    'Mustafapaşa': 'assets/places/mustafapasa.jpg',
    'Ihlara': 'assets/places/ihlara.jpg',
    'Derinkuyu': 'assets/places/derinkuyu.jpg',
    'Paşabağ': 'assets/places/pasabag.jpg',
  };
}
