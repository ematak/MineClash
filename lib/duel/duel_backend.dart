import 'duel_models.dart';

/// Düello odasının okuma ve yazma kapısı.
abstract class DuelBackend {
  Future<String> ensurePlayer();

  Future<DuelSetup> createRoom();

  /// Açık hızlı odaya katılır; yoksa yeni oda kurup sıraya yazar.
  Future<DuelSetup> quickMatch();

  Future<DuelSetup> joinRoom(String code);

  Stream<DuelSnapshot> watch(String code);

  Future<void> sendMove(String code, DuelMove move);

  Future<void> sendChat(String code, DuelChatMessage message);

  Future<void> voteRematch(String code, String playerId);

  Future<void> restartRoom(String code, DuelSetup next);

  Future<void> leave(String code, String playerId);
}
