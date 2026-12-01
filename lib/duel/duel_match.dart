import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'duel_backend.dart';
import 'duel_models.dart';

/// Bir oyuncunun düello oturumu. Hamleler tek listede birikir.
class DuelMatch extends ChangeNotifier {
  DuelMatch._({
    required this.backend,
    required this.playerId,
    required DuelSetup setup,
  }) : _setup = setup;

  final DuelBackend backend;
  final String playerId;
  DuelSetup _setup;
  List<DuelMove> _moves = const [];
  List<DuelChatMessage> _messages = const [];
  Set<String> _rematch = const {};
  StreamSubscription<DuelSnapshot>? _subscription;
  String? connectionError;
  var _sequence = 0;
  var _closed = false;
  var _restarting = false;
  final Random _random = Random();

  DuelSetup get setup => _setup;

  List<DuelMove> get moves => _moves;

  List<DuelChatMessage> get messages => _messages;

  Set<String> get rematchIds => _rematch;

  bool get wantsRematch => _rematch.contains(playerId);

  bool get isLive => _setup.isLive;

  static Future<DuelMatch> host(DuelBackend backend) async {
    final playerId = await backend.ensurePlayer();
    final setup = await backend.createRoom();
    final match = DuelMatch._(
      backend: backend,
      playerId: playerId,
      setup: setup,
    );
    match._listen();
    return match;
  }

  static Future<DuelMatch> quick(DuelBackend backend) async {
    final playerId = await backend.ensurePlayer();
    final setup = await backend.quickMatch();
    final match = DuelMatch._(
      backend: backend,
      playerId: playerId,
      setup: setup,
    );
    match._listen();
    return match;
  }

  static Future<DuelMatch> join(DuelBackend backend, String code) async {
    final playerId = await backend.ensurePlayer();
    final setup = await backend.joinRoom(code);
    final match = DuelMatch._(
      backend: backend,
      playerId: playerId,
      setup: setup,
    );
    match._listen();
    return match;
  }

  void sendAction(String action, int row, int col) {
    if (_closed) return;
    final move = DuelMove(
      id: _nextId(),
      playerId: playerId,
      action: action,
      row: row,
      col: col,
    );
    backend.sendMove(setup.code, move);
  }

  void sendChat(String text) {
    if (_closed) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final message = DuelChatMessage(
      id: _nextId(),
      playerId: playerId,
      text: trimmed.length > 140 ? trimmed.substring(0, 140) : trimmed,
    );
    backend.sendChat(setup.code, message);
  }

  void voteRematch() {
    if (_closed || _rematch.contains(playerId)) return;
    backend.voteRematch(setup.code, playerId);
  }

  Future<void> close() {
    if (_closed) return Future<void>.value();
    _closed = true;
    final subscription = _subscription;
    _subscription = null;
    subscription?.cancel();
    return backend.leave(setup.code, playerId);
  }

  void _listen() {
    _subscription = backend.watch(setup.code).listen(
      (snapshot) {
        if (_closed) return;
        _setup = snapshot.setup;
        _moves = snapshot.moves;
        _messages = snapshot.messages;
        _rematch = snapshot.rematchIds;
        connectionError = null;
        notifyListeners();
        _maybeRestart(snapshot);
      },
      onError: (Object error) {
        if (_closed) return;
        connectionError =
            error is DuelException ? error.message : 'Bağlantı koptu.';
        notifyListeners();
      },
    );
  }

  void _maybeRestart(DuelSnapshot snapshot) {
    if (_closed || _restarting || playerId != snapshot.setup.hostId) return;
    if (!snapshot.rematchReady()) return;
    _restarting = true;
    final next = snapshot.setup.replay(random: _random);
    backend.restartRoom(snapshot.setup.code, next).whenComplete(() {
      _restarting = false;
    });
  }

  String _nextId() {
    _sequence++;
    final time = DateTime.now().microsecondsSinceEpoch.toString().padLeft(
          16,
          '0',
        );
    return '$time-$playerId-$_sequence';
  }
}
