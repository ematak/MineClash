import 'package:hive/hive.dart';

import 'wallet_store.dart';

/// Altını `mineclash_wallet` kutusunda tutar.
///
/// [Hive.init] veya `Hive.initFlutter` bu kutudan önce çağrılmış olmalıdır.
class HiveWalletStore implements WalletStore {
  HiveWalletStore._(this._box);

  static const boxName = 'mineclash_wallet';
  static const goldKey = 'gold';

  final Box<int> _box;

  static Future<HiveWalletStore> open() async {
    final box = Hive.isBoxOpen(boxName)
        ? Hive.box<int>(boxName)
        : await Hive.openBox<int>(boxName);
    return HiveWalletStore._(box);
  }

  @override
  int readGold() {
    final value = _box.get(goldKey);
    if (value is! int || value < 0) return 0;
    return value;
  }

  @override
  Map<String, int> readStock() {
    final stock = <String, int>{};
    for (final key in _box.keys) {
      if (key == goldKey) continue;
      final value = _box.get(key);
      if (key is! String || value is! int || value <= 0) continue;
      stock[key] = value;
    }
    return stock;
  }

  @override
  Future<void> save({
    required int gold,
    required Map<String, int> stock,
  }) async {
    await _box.put(goldKey, gold < 0 ? 0 : gold);
    final known = <String>{goldKey};
    for (final entry in stock.entries) {
      known.add(entry.key);
      if (entry.value <= 0) {
        await _box.delete(entry.key);
      } else {
        await _box.put(entry.key, entry.value);
      }
    }
    final stale = [
      for (final key in _box.keys)
        if (!known.contains(key)) key,
    ];
    for (final key in stale) {
      await _box.delete(key);
    }
    await _box.flush();
  }
}
