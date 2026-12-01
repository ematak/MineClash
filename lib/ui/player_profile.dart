import 'package:flutter/foundation.dart';

import '../ranking/firebase_ranking.dart';
import '../storage/memory_profile_store.dart';
import '../storage/profile_store.dart';

class LevelTimeRecord {
  const LevelTimeRecord({
    required this.level,
    required this.seconds,
  });

  final int level;
  final int seconds;
}

class RankEntry {
  const RankEntry({
    required this.name,
    required this.level,
    required this.seconds,
    required this.isPlayer,
  });

  final String name;
  final int level;
  final int seconds;
  final bool isPlayer;
}

/// Yerel profil + Firebase bölüm sıralaması.
class PlayerProfile extends ChangeNotifier {
  PlayerProfile({
    ProfileStore? store,
    FirebaseRanking? ranking,
  })  : _store = store ?? MemoryProfileStore(),
        _ranking = ranking {
    final saved = _store.readDisplayName();
    if (saved != null && saved.isNotEmpty) _displayName = saved;
    _playerId = _store.readPlayerId();
    _bestSeconds.addAll(_store.readBestSeconds());
  }

  final ProfileStore _store;
  final FirebaseRanking? _ranking;
  String _displayName = 'Kaşif';
  String? _playerId;
  final Map<int, int> _bestSeconds = {};
  final Map<int, List<RankEntry>> _remoteLevels = {};
  List<RankEntry> _remoteOverall = const [];
  var _syncing = false;

  /// Çevrimdışı yedek rakipler (Firebase boşken).
  static const Map<String, Map<int, int>> ghostTimes = {
    'HızlıAyşe': {1: 28, 2: 34, 3: 41, 4: 48, 5: 55, 8: 72, 12: 95},
    'BoğazCan': {1: 36, 2: 44, 3: 52, 4: 61, 5: 70, 7: 88, 10: 110},
    'KapadokyaAsı': {1: 45, 2: 55, 3: 66, 4: 78, 6: 92, 9: 120},
    'GalataGezgin': {1: 52, 2: 64, 3: 76, 5: 98, 8: 130},
    'ModaRüzgarı': {1: 60, 2: 75, 3: 90, 4: 105, 6: 140},
  };

  String get displayName => _displayName;

  String? get playerId => _playerId;

  bool get syncing => _syncing;

  bool get hasCustomName {
    final saved = _store.readDisplayName();
    return saved != null && saved.trim().isNotEmpty;
  }

  int? bestSecondsFor(int level) => _bestSeconds[level];

  List<LevelTimeRecord> get records {
    final list = [
      for (final e in _bestSeconds.entries)
        LevelTimeRecord(level: e.key, seconds: e.value),
    ]..sort((a, b) => a.level.compareTo(b.level));
    return list;
  }

  /// Bu bitiş süresine göre bölüm sırası (1 = en hızlı).
  int placeForClear(int level, Duration clearTime) {
    final seconds = _secondsOf(clearTime);
    var faster = 0;
    final remote = _remoteLevels[level];
    if (remote != null && remote.isNotEmpty) {
      for (final entry in remote) {
        if (!entry.isPlayer && entry.seconds < seconds) faster++;
      }
    } else {
      for (final times in ghostTimes.values) {
        final rival = times[level];
        if (rival != null && rival < seconds) faster++;
      }
    }
    return faster + 1;
  }

  List<RankEntry> leaderboardForLevel(int level) {
    final remote = _remoteLevels[level];
    if (remote != null && remote.isNotEmpty) {
      return List<RankEntry>.of(remote);
    }
    final board = <RankEntry>[
      for (final e in ghostTimes.entries)
        if (e.value[level] != null)
          RankEntry(
            name: e.key,
            level: level,
            seconds: e.value[level]!,
            isPlayer: false,
          ),
    ];
    final mine = _bestSeconds[level];
    if (mine != null) {
      board.add(
        RankEntry(
          name: _displayName,
          level: level,
          seconds: mine,
          isPlayer: true,
        ),
      );
    }
    board.sort((a, b) => a.seconds.compareTo(b.seconds));
    return board;
  }

  List<RankEntry> leaderboard() {
    if (_remoteOverall.isNotEmpty) {
      return List<RankEntry>.of(_remoteOverall);
    }
    final board = <RankEntry>[
      for (final e in ghostTimes.entries) _bestOf(e.key, e.value, false),
    ];
    if (_bestSeconds.isNotEmpty) {
      board.add(_bestOf(_displayName, _bestSeconds, true));
    }
    board.sort((a, b) {
      final byLevel = b.level.compareTo(a.level);
      if (byLevel != 0) return byLevel;
      return a.seconds.compareTo(b.seconds);
    });
    return board;
  }

  RankEntry _bestOf(String name, Map<int, int> times, bool isPlayer) {
    final level = times.keys.reduce((a, b) => a > b ? a : b);
    return RankEntry(
      name: name,
      level: level,
      seconds: times[level]!,
      isPlayer: isPlayer,
    );
  }

  Future<void> setDisplayName(String raw) async {
    final name = raw.trim();
    if (name.isEmpty || name == _displayName) return;
    _displayName = name.length > 16 ? name.substring(0, 16) : name;
    notifyListeners();
    try {
      await _store.saveDisplayName(_displayName);
    } catch (_) {}
    await _publishNameOnly();
  }

  Future<bool> recordClearTime(int level, Duration clearTime) async {
    if (level < 1) return false;
    final seconds = _secondsOf(clearTime);
    final previous = _bestSeconds[level];
    if (previous != null && seconds >= previous) {
      // Daha iyi değil ama yine de sırayı güncellemek için remote çekilebilir.
      return false;
    }
    _bestSeconds[level] = seconds;
    notifyListeners();
    try {
      await _store.saveBestSeconds(_bestSeconds);
    } catch (_) {}
    await _publishClear(level, seconds);
    return true;
  }

  Future<void> refreshRankings({int? focusLevel}) async {
    final ranking = _ranking;
    if (ranking == null || _syncing) return;
    _syncing = true;
    notifyListeners();
    try {
      final id = await _ensurePlayerId();
      final level = focusLevel ??
          (_bestSeconds.isEmpty
              ? 1
              : _bestSeconds.keys.reduce((a, b) => a > b ? a : b));
      final levelBoard =
          await ranking.fetchLevelBoard(level, playerId: id);
      final overall = await ranking.fetchOverall(playerId: id);
      if (levelBoard.isNotEmpty) {
        _remoteLevels[level] = _withLocalPlayer(levelBoard, level);
      }
      if (overall.isNotEmpty) {
        _remoteOverall = _withLocalOverall(overall);
      }
    } catch (_) {
      // Yerel / hayalet sıralama kalsın.
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  List<RankEntry> _withLocalPlayer(List<RankEntry> remote, int level) {
    final mine = _bestSeconds[level];
    if (mine == null) return remote;
    final withoutMe = [
      for (final e in remote)
        if (!e.isPlayer) e,
    ];
    withoutMe.add(
      RankEntry(
        name: _displayName,
        level: level,
        seconds: mine,
        isPlayer: true,
      ),
    );
    withoutMe.sort((a, b) => a.seconds.compareTo(b.seconds));
    return withoutMe;
  }

  List<RankEntry> _withLocalOverall(List<RankEntry> remote) {
    if (_bestSeconds.isEmpty) return remote;
    final local = _bestOf(_displayName, _bestSeconds, true);
    final withoutMe = [
      for (final e in remote)
        if (!e.isPlayer) e,
    ]..add(local);
    withoutMe.sort((a, b) {
      final byLevel = b.level.compareTo(a.level);
      if (byLevel != 0) return byLevel;
      return a.seconds.compareTo(b.seconds);
    });
    return withoutMe;
  }

  Future<String> _ensurePlayerId() async {
    final existing = _playerId;
    final ranking = _ranking;
    if (existing != null && existing.isNotEmpty) {
      await ranking?.ensurePlayer(preferredId: existing);
      return existing;
    }
    final id = await ranking?.ensurePlayer() ??
        'local-${DateTime.now().microsecondsSinceEpoch}';
    _playerId = id;
    try {
      await _store.savePlayerId(id);
    } catch (_) {}
    return id;
  }

  Future<void> _publishClear(int level, int seconds) async {
    final ranking = _ranking;
    if (ranking == null) return;
    try {
      final id = await _ensurePlayerId();
      final bestLevel = _bestSeconds.keys.reduce((a, b) => a > b ? a : b);
      await ranking.publishClear(
        playerId: id,
        name: _displayName,
        level: level,
        seconds: seconds,
        bestLevel: bestLevel,
        bestLevelSeconds: _bestSeconds[bestLevel]!,
      );
      await refreshRankings(focusLevel: level);
    } catch (_) {}
  }

  Future<void> _publishNameOnly() async {
    final ranking = _ranking;
    if (ranking == null || _bestSeconds.isEmpty) return;
    try {
      final id = await _ensurePlayerId();
      final bestLevel = _bestSeconds.keys.reduce((a, b) => a > b ? a : b);
      await ranking.publishClear(
        playerId: id,
        name: _displayName,
        level: bestLevel,
        seconds: _bestSeconds[bestLevel]!,
        bestLevel: bestLevel,
        bestLevelSeconds: _bestSeconds[bestLevel]!,
      );
    } catch (_) {}
  }

  static int _secondsOf(Duration clearTime) {
    if (clearTime.inMilliseconds <= 0) return 0;
    return (clearTime.inMilliseconds + 999) ~/ 1000;
  }
}

String formatClearTime(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  if (m <= 0) return '${s}s';
  return '$m:${s.toString().padLeft(2, '0')}';
}

String levelRankMessage(int place) {
  return 'Bu bölümde genelde $place. sırada bitirdiniz';
}
