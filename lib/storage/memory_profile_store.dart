import 'profile_store.dart';

class MemoryProfileStore implements ProfileStore {
  String? _name;
  String? _playerId;
  final Map<int, int> _best = {};

  @override
  String? readDisplayName() => _name;

  @override
  String? readPlayerId() => _playerId;

  @override
  Map<int, int> readBestSeconds() => Map<int, int>.from(_best);

  @override
  Future<void> saveDisplayName(String name) async {
    _name = name;
  }

  @override
  Future<void> savePlayerId(String playerId) async {
    _playerId = playerId;
  }

  @override
  Future<void> saveBestSeconds(Map<int, int> bestSeconds) async {
    _best
      ..clear()
      ..addAll(bestSeconds);
  }
}
