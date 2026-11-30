import 'pre_game_perk.dart';

/// Altınla alınan özelliklerin fiyatı ve açıklaması.
abstract final class PerkOffer {
  static const missilePrice = 75;
  static const missileTitle = 'Mayın Füzesi';
  static const missileDetail =
      'Bir mayın imha edilir. Çevresi açılır, yanındakiler bayraklanır.';

  /// Mağazada reklam izleyerek alınan altın paketleri.
  static const goldAdPacks = <({int ads, int gold})>[
    (ads: 1, gold: 50),
    (ads: 2, gold: 120),
    (ads: 3, gold: 200),
  ];

  static int price(PreGamePerk perk) {
    return switch (perk) {
      PreGamePerk.wideOpening => 100,
      PreGamePerk.autoScout => 100,
    };
  }

  static String money(int amount) => '$amount\$';

  static String priceLabel(PreGamePerk perk) => money(price(perk));

  static String get missilePriceLabel => money(missilePrice);

  static String title(PreGamePerk perk) {
    return switch (perk) {
      PreGamePerk.wideOpening => 'Geniş açılış',
      PreGamePerk.autoScout => 'Mayın keşfi',
    };
  }

  static String detail(PreGamePerk perk) {
    return switch (perk) {
      PreGamePerk.wideOpening =>
        'Ortadaki kareler 5×5 kendiliğinden güvenli açılır.',
      PreGamePerk.autoScout => 'İki gizli mayın bayraklanır.',
    };
  }
}
