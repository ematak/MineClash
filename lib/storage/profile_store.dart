/// Oyuncu adı, kimlik ve seviye rekor süreleri (saniye).
abstract class ProfileStore {
  String? readDisplayName();

  String? readPlayerId();

  Map<int, int> readBestSeconds();

  Future<void> saveDisplayName(String name);

  Future<void> savePlayerId(String playerId);

  Future<void> saveBestSeconds(Map<int, int> bestSeconds);
}
