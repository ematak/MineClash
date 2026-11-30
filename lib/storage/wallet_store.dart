/// Altın bakiyesi ve satın alınmış özellik adetleri.
abstract class WalletStore {
  int readGold();

  Map<String, int> readStock();

  Future<void> save({
    required int gold,
    required Map<String, int> stock,
  });
}
