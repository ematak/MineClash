import 'package:hive/hive.dart';

import 'profile_store.dart';

/// Profili `mineclash_profile` kutusunda tutar.
class HiveProfileStore implements ProfileStore {
  HiveProfileStore._(this._box);

  static const boxName = 'mineclash_profile';
  static const _nameKey = 'displayName';
  static const _playerIdKey = 'playerId';
  static const _timesKey = 'bestSeconds';

  final Box<dynamic> _box;

  static Future<HiveProfileStore> open() async {
    final box = Hive.isBoxOpen(boxName)
        ? Hive.box<dynamic>(boxName)
        : await Hive.openBox<dynamic>(boxName);
    return HiveProfileStore._(box);
  }

  @override
  String? readDisplayName() {
    final value = _box.get(_nameKey);
    if (value is! String) return null;
    final name = value.trim();
    return name.isEmpty ? null : name;
  }

  @override
  String? readPlayerId() {
    final value = _box.get(_playerIdKey);
    if (value is! String) return null;
    final id = value.trim();
    return id.isEmpty ? null : id;
  }

  @override
  Map<int, int> readBestSeconds() {
    final raw = _box.get(_timesKey);
    if (raw is! Map) return {};
    final out = <int, int>{};
    for (final entry in raw.entries) {
      final level = entry.key is int
          ? entry.key as int
          : int.tryParse('${entry.key}');
      final seconds = entry.value is int
          ? entry.value as int
          : int.tryParse('${entry.value}');
      if (level == null || seconds == null || level < 1 || seconds < 0) {
        continue;
      }
      out[level] = seconds;
    }
    return out;
  }

  @override
  Future<void> saveDisplayName(String name) async {
    await _box.put(_nameKey, name.trim());
    await _box.flush();
  }

  @override
  Future<void> savePlayerId(String playerId) async {
    await _box.put(_playerIdKey, playerId.trim());
    await _box.flush();
  }

  @override
  Future<void> saveBestSeconds(Map<int, int> bestSeconds) async {
    await _box.put(
      _timesKey,
      {for (final e in bestSeconds.entries) '${e.key}': e.value},
    );
    await _box.flush();
  }
}
