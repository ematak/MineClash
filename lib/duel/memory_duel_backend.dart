import 'dart:async';
import 'dart:math';

import 'duel_backend.dart';
import 'duel_models.dart';

/// Süreç içi odalar. İki [MemoryDuelBackend] aynı hub'ı paylaşınca buluşur.
class MemoryDuelHub {
  final Map<String, DuelSetup> rooms = {};
  final Map<String, List<DuelMove>> moves = {};
  final Map<String, List<DuelChatMessage>> chats = {};
  final Map<String, Set<String>> rematch = {};
  final Map<String, List<void Function(DuelSnapshot)>> listeners = {};
  /// Hemen Oyna sırası: dolu olmayan hızlı oda kodu.
  String? quickCode;

  DuelSnapshot? snapshot(String code) {
    final setup = rooms[code];
    if (setup == null) return null;
    final played = List<DuelMove>.of(moves[code] ?? []);
    played.sort((a, b) => a.id.compareTo(b.id));
    final messages = List<DuelChatMessage>.of(chats[code] ?? []);
    messages.sort((a, b) => a.id.compareTo(b.id));
    return DuelSnapshot(
      setup: setup,
      moves: played,
      messages: messages,
      rematchIds: Set<String>.of(rematch[code] ?? const {}),
    );
  }

  void emit(String code) {
    final snapshot = this.snapshot(code);
    if (snapshot == null) return;
    final current = List<void Function(DuelSnapshot)>.of(listeners[code] ?? []);
    for (final listener in current) {
      listener(snapshot);
    }
  }
}

/// Aynı süreçteki bir oyuncu. Rakip için ikinci bir örnek açılır.
class MemoryDuelBackend implements DuelBackend {
  MemoryDuelBackend({MemoryDuelHub? hub, Random? random})
      : hub = hub ?? MemoryDuelHub(),
        _random = random ?? Random();

  final MemoryDuelHub hub;
  final Random _random;
  String? _playerId;

  @override
  Future<String> ensurePlayer() async {
    return _playerId ??= _newId();
  }

  @override
  Future<DuelSetup> createRoom() async {
    final hostId = await ensurePlayer();
    final code = _code();
    final setup = DuelSetup.fresh(hostId: hostId, code: code, random: _random);
    hub.rooms[code] = setup;
    hub.moves[code] = [];
    hub.chats[code] = [];
    hub.rematch[code] = {};
    hub.emit(code);
    return setup;
  }

  @override
  Future<DuelSetup> quickMatch() async {
    final me = await ensurePlayer();
    final waiting = hub.quickCode;
    if (waiting != null) {
      final open = hub.rooms[waiting];
      if (open != null && open.guestId == null && open.hostId != me) {
        hub.quickCode = null;
        return joinRoom(waiting);
      }
      if (open == null || open.guestId != null) {
        hub.quickCode = null;
      } else if (open.hostId == me) {
        return open;
      }
    }
    final setup = await createRoom();
    hub.quickCode = setup.code;
    return setup;
  }

  @override
  Future<DuelSetup> joinRoom(String rawCode) async {
    final guestId = await ensurePlayer();
    final code = normalizeDuelCode(rawCode);
    if (code.isEmpty) throw DuelException('Kodu girin.');
    final setup = hub.rooms[code];
    if (setup == null) throw DuelException('Bu kodla bir oda yok.');
    if (setup.hostId == guestId || setup.guestId == guestId) return setup;
    if (setup.guestId != null) throw DuelException('Oda dolu.');
    final next = setup.copyWith(guestId: guestId);
    hub.rooms[code] = next;
    if (hub.quickCode == code) hub.quickCode = null;
    hub.emit(code);
    return next;
  }

  @override
  Stream<DuelSnapshot> watch(String code) {
    late StreamController<DuelSnapshot> controller;
    void onSnapshot(DuelSnapshot snapshot) {
      if (!controller.isClosed) controller.add(snapshot);
    }

    controller = StreamController<DuelSnapshot>(
      onListen: () {
        final room = hub.listeners.putIfAbsent(code, () => []);
        room.add(onSnapshot);
        final current = hub.snapshot(code);
        if (current != null) onSnapshot(current);
      },
      onCancel: () {
        hub.listeners[code]?.remove(onSnapshot);
      },
    );
    return controller.stream;
  }

  @override
  Future<void> sendMove(String code, DuelMove move) async {
    final room = hub.moves[code];
    if (room == null) throw DuelException('Bu kodla bir oda yok.');
    if (room.any((existing) => existing.id == move.id)) return;
    room.add(move);
    hub.emit(code);
  }

  @override
  Future<void> sendChat(String code, DuelChatMessage message) async {
    final room = hub.chats[code];
    if (room == null) throw DuelException('Bu kodla bir oda yok.');
    if (message.text.trim().isEmpty) return;
    if (room.any((existing) => existing.id == message.id)) return;
    room.add(message);
    hub.emit(code);
  }

  @override
  Future<void> voteRematch(String code, String playerId) async {
    final votes = hub.rematch[code];
    if (votes == null) throw DuelException('Bu kodla bir oda yok.');
    votes.add(playerId);
    hub.emit(code);
  }

  @override
  Future<void> restartRoom(String code, DuelSetup next) async {
    final setup = hub.rooms[code];
    final votes = hub.rematch[code];
    if (setup == null || votes == null) {
      throw DuelException('Bu kodla bir oda yok.');
    }
    final guest = setup.guestId;
    if (guest == null ||
        !votes.contains(setup.hostId) ||
        !votes.contains(guest)) {
      return;
    }
    votes.clear();
    hub.rooms[code] = next;
    hub.moves[code] = [];
    hub.emit(code);
  }

  @override
  Future<void> leave(String code, String playerId) async {}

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
}
