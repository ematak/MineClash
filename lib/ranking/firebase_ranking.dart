import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mineclash/firebase_options.dart';

import '../ui/player_profile.dart';

/// Bölüm sürelerini Realtime Database'de tutar.
///
/// Yol: `leaderboards/{level}/{playerId}` → `{name, seconds}`
/// Özet: `players/{playerId}` → `{name, level, seconds}`
class FirebaseRanking {
  FirebaseRanking({
    http.Client? client,
    String? databaseUrl,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        _databaseUrl = _trim(databaseUrl ?? MineClashFirebase.databaseUrl),
        _apiKey = apiKey ?? MineClashFirebase.apiKey;

  final http.Client _client;
  final String _databaseUrl;
  final String _apiKey;
  String? _token;
  String? _playerId;

  Future<String> ensurePlayer({String? preferredId}) async {
    if (_playerId != null) return _playerId!;
    await _signIn();
    if (preferredId != null && preferredId.isNotEmpty) {
      _playerId = preferredId;
    }
    return _playerId ??= _newId();
  }

  Future<void> publishClear({
    required String playerId,
    required String name,
    required int level,
    required int seconds,
    required int bestLevel,
    required int bestLevelSeconds,
  }) async {
    await ensurePlayer(preferredId: playerId);
    await _write('/leaderboards/$level/$playerId', {
      'name': name,
      'seconds': seconds,
    });
    await _write('/players/$playerId', {
      'name': name,
      'level': bestLevel,
      'seconds': bestLevelSeconds,
    });
  }

  Future<List<RankEntry>> fetchLevelBoard(int level, {String? playerId}) async {
    await ensurePlayer(preferredId: playerId);
    final raw = await _read('/leaderboards/$level');
    if (raw is! Map) return const [];
    final board = <RankEntry>[];
    for (final entry in raw.entries) {
      final id = '${entry.key}';
      final value = entry.value;
      if (value is! Map) continue;
      final name = value['name'];
      final seconds = value['seconds'];
      final sec = seconds is int ? seconds : int.tryParse('$seconds');
      if (name is! String || sec == null || sec < 0) continue;
      board.add(
        RankEntry(
          name: name,
          level: level,
          seconds: sec,
          isPlayer: playerId != null && id == playerId,
        ),
      );
    }
    board.sort((a, b) => a.seconds.compareTo(b.seconds));
    return board;
  }

  Future<List<RankEntry>> fetchOverall({String? playerId}) async {
    await ensurePlayer(preferredId: playerId);
    final raw = await _read('/players');
    if (raw is! Map) return const [];
    final board = <RankEntry>[];
    for (final entry in raw.entries) {
      final id = '${entry.key}';
      final value = entry.value;
      if (value is! Map) continue;
      final name = value['name'];
      final level = value['level'];
      final seconds = value['seconds'];
      final lvl = level is int ? level : int.tryParse('$level');
      final sec = seconds is int ? seconds : int.tryParse('$seconds');
      if (name is! String || lvl == null || sec == null || lvl < 1 || sec < 0) {
        continue;
      }
      board.add(
        RankEntry(
          name: name,
          level: lvl,
          seconds: sec,
          isPlayer: playerId != null && id == playerId,
        ),
      );
    }
    board.sort((a, b) {
      final byLevel = b.level.compareTo(a.level);
      if (byLevel != 0) return byLevel;
      return a.seconds.compareTo(b.seconds);
    });
    return board;
  }

  Future<Object?> _read(String path) async {
    final response = await _send('GET', path, null);
    if (response.statusCode >= 400) return null;
    if (response.body.isEmpty || response.body == 'null') return null;
    return jsonDecode(response.body);
  }

  Future<void> _write(String path, Object body) async {
    final response = await _send('PUT', path, body);
    if (response.statusCode == 401 || response.statusCode == 403) {
      _token = null;
      if (await _signIn()) {
        final retry = await _send('PUT', path, body);
        if (retry.statusCode < 400) return;
      }
      return;
    }
  }

  Future<http.Response> _send(String method, String path, Object? body) async {
    final request = http.Request(method, _uri(path));
    request.headers['Content-Type'] = 'application/json';
    if (body != null) request.body = jsonEncode(body);
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<bool> _signIn() async {
    if (_token != null) return true;
    try {
      final response = await _client.post(
        Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$_apiKey',
        ),
        headers: const {'Content-Type': 'application/json'},
        body: '{"returnSecureToken":true}',
      );
      if (response.statusCode != 200) return false;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return false;
      final token = decoded['idToken'];
      final localId = decoded['localId'];
      if (token is! String || token.isEmpty) return false;
      _token = token;
      if (localId is String && localId.isNotEmpty) _playerId ??= localId;
      return true;
    } catch (_) {
      return false;
    }
  }

  Uri _uri(String path) {
    final query = <String, String>{};
    final token = _token;
    if (token != null) query['auth'] = token;
    return Uri.parse('$_databaseUrl$path.json').replace(
      queryParameters: query.isEmpty ? null : query,
    );
  }

  String _newId() {
    final now = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return 'p$now';
  }

  static String _trim(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}
