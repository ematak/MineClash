import 'package:flutter/foundation.dart';

import '../models/level_tier.dart';
import '../models/perk_offer.dart';
import '../models/pre_game_perk.dart';
import '../storage/star_store.dart';
import '../storage/wallet_store.dart';

/// Kampanya ilerlemesi. Yıldızlar [StarStore] varsa diske de yazılır.
class CampaignProgress extends ChangeNotifier {
  CampaignProgress({
    this.levelCount = 40,
    Map<int, int>? stars,
    StarStore? store,
    WalletStore? wallet,
    int? gold,
    Map<PreGamePerk, int>? stock,
    int? missiles,
  })  : _store = store,
        _wallet = wallet {
    if (stars != null) _stars.addAll(stars);
    if (gold != null) {
      _gold = gold;
    } else if (wallet != null) {
      _gold = wallet.readGold();
    }
    if (stock != null) {
      _stock.addAll(stock);
    } else if (wallet != null) {
      for (final entry in wallet.readStock().entries) {
        final perk = _perkNamed(entry.key);
        if (perk != null) _stock[perk] = entry.value;
      }
    }
    if (missiles != null) {
      _missiles = missiles;
    } else if (wallet != null) {
      final saved = wallet.readStock()[missileStockKey];
      if (saved != null && saved > 0) _missiles = saved;
    }
    _deriveUnlocked();
  }

  factory CampaignProgress.restored(StarStore store, {WalletStore? wallet}) {
    return CampaignProgress(
      stars: store.readAll(),
      store: store,
      wallet: wallet,
    );
  }

  final int levelCount;
  final StarStore? _store;
  final WalletStore? _wallet;
  int unlockedLevel = 1;
  int _gold = 0;
  int _missiles = 0;
  final Map<int, int> _stars = {};
  final Map<PreGamePerk, int> _stock = {};

  static const missileStockKey = 'mineMissile';

  int get gold => _gold;

  int get missiles => _missiles;

  int stockOf(PreGamePerk perk) => _stock[perk] ?? 0;

  int starsFor(int level) => _stars[level] ?? 0;

  bool isUnlocked(int level) => level >= 1 && level <= unlockedLevel;

  bool isCurrent(int level) => level == unlockedLevel;

  Future<void> recordWin(
    int level,
    int stars, {
    Duration clearTime = Duration.zero,
  }) async {
    // clearTime profil sıralamasında kullanılır; yıldız kaydı buradadır.
    if (level < 1 || level > levelCount || stars <= 0) return;
    final firstClear = starsFor(level) == 0;
    final best = stars > starsFor(level) ? stars : starsFor(level);
    var changed = false;
    if (best != _stars[level]) {
      _stars[level] = best;
      changed = true;
    }
    if (level == unlockedLevel && unlockedLevel < levelCount) {
      unlockedLevel = level + 1;
      changed = true;
    }
    if (firstClear) {
      _gold += LevelRules.goldFor(level);
      changed = true;
    }
    if (!changed) return;
    notifyListeners();
    try {
      await _store?.write(level, best);
    } catch (_) {}
    if (firstClear) await _persistWallet();
  }

  /// Mağazadan altın ekler ve bakiyeyi kaydeder.
  void buyGold(int amount) {
    if (amount <= 0) return;
    _gold += amount;
    notifyListeners();
    _persistWallet();
  }

  /// Yeterli altın varsa stoka bir adet ekler.
  bool buy(PreGamePerk perk) {
    final price = PerkOffer.price(perk);
    if (_gold < price) return false;
    _gold -= price;
    _stock[perk] = stockOf(perk) + 1;
    notifyListeners();
    _persistWallet();
    return true;
  }

  /// Stoktan bir adet düşer. Oyun ekranı bunu özelliği bağlarken çağırır.
  bool buyMissile() {
    if (_gold < PerkOffer.missilePrice) return false;
    _gold -= PerkOffer.missilePrice;
    _missiles++;
    notifyListeners();
    _persistWallet();
    return true;
  }

  bool takeMissile() {
    if (_missiles <= 0) return false;
    _missiles--;
    notifyListeners();
    _persistWallet();
    return true;
  }

  bool take(PreGamePerk perk) {
    final owned = stockOf(perk);
    if (owned <= 0) return false;
    if (owned == 1) {
      _stock.remove(perk);
    } else {
      _stock[perk] = owned - 1;
    }
    notifyListeners();
    _persistWallet();
    return true;
  }

  Future<void> _persistWallet() async {
    final wallet = _wallet;
    if (wallet == null) return;
    try {
      await wallet.save(
        gold: _gold,
        stock: {
          for (final entry in _stock.entries) entry.key.name: entry.value,
          if (_missiles > 0) missileStockKey: _missiles,
        },
      );
    } catch (_) {}
  }

  PreGamePerk? _perkNamed(String name) {
    for (final perk in PreGamePerk.values) {
      if (perk.name == name) return perk;
    }
    return null;
  }

  void _deriveUnlocked() {
    var level = 1;
    while (level <= levelCount && starsFor(level) > 0) {
      level++;
    }
    unlockedLevel = level;
  }
}
