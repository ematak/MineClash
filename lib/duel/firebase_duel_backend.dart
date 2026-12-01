import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:mineclash/firebase_options.dart';

import 'duel_backend.dart';
import 'duel_models.dart';
import 'firebase_event_parser.dart';

/// Realtime Database REST arabirimi.
///
/// Oda `duels/{kod}` altına yazılır. Aynı [DuelSetup.seed] ve güvenli kare
/// iki cihazda da aynı tahtayı üretir. Hamleler `moves/{id}` ile tek oyuna yazılır.
class FirebaseDuelBackend implements DuelBackend {
  FirebaseDuelBackend({
    http.Client? client,
    Random? random,
    String? databaseUrl,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        _random = random ?? Random(),
        _databaseUrl = _trim(databaseUrl ?? MineClashFirebase.databaseUrl),
        _apiKey = apiKey ?? MineClashFirebase.apiKey;

  final http.Client _client;
  final Random _random;
  final String _databaseUrl;
  final String _apiKey;
  String? _playerId;
  String? _token;

  @override
  Future<String> ensurePlayer() async {
    if (_playerId != null) return _playerId!;
    await _signIn();
    return _playerId ??= _newId();
  }

  @override
  Future<DuelSetup> createRoom() async {
    final hostId = await ensurePlayer();
    for (var attempt = 0; attempt < 4; attempt++) {
      final code = _code();
      final existing = await _read(code);
      if (existing != null) continue;
      final setup = DuelSetup.fresh(
        hostId: hostId,
        code: code,
        random: _random,
      );
      await _write('/duels/$code', setup.toJson());
      return setup;
    }
    throw DuelException('Oda kodu üretilemedi.');
  }

  @override
  Future<DuelSetup> quickMatch() async {
    final me = await ensurePlayer();
    final queued = await _readQueue();
    if (queued != null && queued.isNotEmpty) {
      try {
        return await joinRoom(queued);
      } on DuelException {
        await _clearQueueIf(queued);
      }
    }
    final setup = await createRoom();
    await _write('/matchmaking/open', {
      'code': setup.code,
      'hostId': me,
    });
    return setup;
  }

  @override
  Future<DuelSetup> joinRoom(String rawCode) async {
    final guestId = await ensurePlayer();
    final code = normalizeDuelCode(rawCode);
    if (code.isEmpty) throw DuelException('Kodu girin.');
    final tagged = await _readTagged(code);
    final setup = tagged.setup;
    if (setup == null) throw DuelException('Bu kodla bir oda yok.');
    if (setup.hostId == guestId || setup.guestId == guestId) return setup;
    if (setup.guestId != null) throw DuelException('Oda dolu.');
    final next = setup.copyWith(guestId: guestId);
    final response = await _send(
      'PUT',
      '/duels/$code',
      next.toJson(),
      headers: tagged.etag == null ? null : {'if-match': tagged.etag!},
    );
    if (response.statusCode == 412) throw DuelException('Oda dolu.');
    _ensureOk(response);
    await _clearQueueIf(code);
    return next;
  }

  Future<String?> _readQueue() async {
    final response = await _send('GET', '/matchmaking/open', null);
    _ensureOk(response);
    if (response.body.isEmpty || response.body == 'null') return null;
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return null;
    final code = decoded['code'];
    return code is String ? normalizeDuelCode(code) : null;
  }

  Future<void> _clearQueueIf(String code) async {
    final queued = await _readQueue();
    if (queued == code) {
      await _delete('/matchmaking/open');
    }
  }

  @override
  Stream<DuelSnapshot> watch(String code) async* {
    final request = http.Request('GET', _uri('/duels/$code'));
    request.headers['Accept'] = 'text/event-stream';
    final response = await _client.send(request);
    if (response.statusCode >= 400) {
      final body = await response.stream.bytesToString();
      throw DuelException(_failure(response.statusCode, body));
    }
    final parser = FirebaseEventParser();
    final lines = response.stream.transform(utf8.decoder).transform(
          const LineSplitter(),
        );
    await for (final line in lines) {
      final snapshot = parser.addLine(line, code: code);
      if (snapshot != null) yield snapshot;
    }
  }

  @override
  Future<void> sendMove(String code, DuelMove move) async {
    await _write('/duels/$code/moves/${move.id}', move.toJson());
  }

  @override
  Future<void> sendChat(String code, DuelChatMessage message) async {
    final text = message.text.trim();
    if (text.isEmpty) return;
    await _write('/duels/$code/chat/${message.id}', {
      'playerId': message.playerId,
      'text': text,
    });
  }

  @override
  Future<void> voteRematch(String code, String playerId) async {
    await _write('/duels/$code/rematch/$playerId', true);
  }

  @override
  Future<void> restartRoom(String code, DuelSetup next) async {
    await _write('/duels/$code/seed', next.seed);
    await _write('/duels/$code/safeRow', next.safeRow);
    await _write('/duels/$code/safeCol', next.safeCol);
    await _write('/duels/$code/round', next.round);
    await _delete('/duels/$code/moves');
    await _delete('/duels/$code/rematch');
  }

  @override
  Future<void> leave(String code, String playerId) async {}

  Future<DuelSetup?> _read(String code) async {
    return (await _readTagged(code)).setup;
  }

  Future<({DuelSetup? setup, String? etag})> _readTagged(String code) async {
    final response = await _send(
      'GET',
      '/duels/$code',
      null,
      headers: const {'X-Firebase-ETag': 'true'},
    );
    _ensureOk(response);
    if (response.body.isEmpty || response.body == 'null') {
      return (setup: null, etag: response.headers['etag']);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw DuelException('Oda okunamadı.');
    return (
      setup: DuelSetup.fromJson(code, Map<String, dynamic>.from(decoded)),
      etag: response.headers['etag'],
    );
  }

  Future<void> _write(String path, Object? body) async {
    final response = await _send('PUT', path, body);
    if (response.statusCode == 401 || response.statusCode == 403) {
      final signedIn = await _signIn();
      if (signedIn) {
        final retry = await _send('PUT', path, body);
        _ensureOk(retry);
        return;
      }
    }
    _ensureOk(response);
  }

  Future<http.Response> _send(
    String method,
    String path,
    Object? body, {
    Map<String, String>? headers,
    bool encodeNull = false,
  }) async {
    try {
      final request = http.Request(method, _uri(path));
      request.headers['Content-Type'] = 'application/json';
      if (headers != null) request.headers.addAll(headers);
      if (body != null || encodeNull) request.body = jsonEncode(body);
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    } catch (_) {
      throw DuelException('Firebase bağlantısı kurulamadı.');
    }
  }

  Future<void> _delete(String path) async {
    final response = await _send('PUT', path, null, encodeNull: true);
    _ensureOk(response);
  }

  void _ensureOk(http.Response response) {
    if (response.statusCode < 400) return;
    throw DuelException(_failure(response.statusCode, response.body));
  }

  String _failure(int status, String body) {
    if (status == 401 || status == 403 || body.contains('Permission denied')) {
      return 'Firebase düello yazmasını reddetti. Realtime Database kurallarında duels yolunu açın.';
    }
    return 'Firebase yanıt vermedi ($status).';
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
      if (localId is String && localId.isNotEmpty) _playerId = localId;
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

  String _code() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(
      5,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
  }

  String _newId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      16,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
  }

  static String _trim(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}
