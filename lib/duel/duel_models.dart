import 'dart:math';

import 'package:mineclash/mineclash.dart';

/// Firebase'in reddettiği ya da bulunamayan oda.
class DuelException implements Exception {
  DuelException(this.message);

  final String message;

  @override
  String toString() => message;
}

enum DuelVerdict { won, lost }

/// Odanın kuralları. Tahta [levelNumber] ve [seed] ile iki tarafta da kurulur.
class DuelSetup {
  const DuelSetup({
    required this.code,
    required this.seed,
    required this.levelNumber,
    required this.safeRow,
    required this.safeCol,
    required this.hostId,
    this.guestId,
    this.round = 0,
  });

  final String code;
  final int seed;
  final int levelNumber;
  final int safeRow;
  final int safeCol;
  final String hostId;
  final String? guestId;
  final int round;

  bool get isLive => guestId != null && guestId!.isNotEmpty;

  LevelConfig get config => LevelGenerator.forLevel(levelNumber);

  DuelSetup copyWith({String? guestId}) {
    return DuelSetup(
      code: code,
      seed: seed,
      levelNumber: levelNumber,
      safeRow: safeRow,
      safeCol: safeCol,
      hostId: hostId,
      guestId: guestId ?? this.guestId,
      round: round,
    );
  }

  DuelSetup replay({required Random random}) {
    final safe = duelSafeCell(config);
    return DuelSetup(
      code: code,
      seed: random.nextInt(1 << 30),
      levelNumber: levelNumber,
      safeRow: safe.$1,
      safeCol: safe.$2,
      hostId: hostId,
      guestId: guestId,
      round: round + 1,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'seed': seed,
      'levelNumber': levelNumber,
      'safeRow': safeRow,
      'safeCol': safeCol,
      'hostId': hostId,
      'guestId': guestId,
      'round': round,
    };
  }

  static DuelSetup fresh({
    required String hostId,
    required String code,
    required Random random,
    int levelNumber = 8,
  }) {
    final config = LevelGenerator.forLevel(levelNumber);
    final safe = duelSafeCell(config);
    return DuelSetup(
      code: code,
      seed: random.nextInt(1 << 30),
      levelNumber: levelNumber,
      safeRow: safe.$1,
      safeCol: safe.$2,
      hostId: hostId,
    );
  }

  static DuelSetup fromJson(String code, Map<String, dynamic> json) {
    final guest = json['guestId'];
    return DuelSetup(
      code: code,
      seed: _asInt(json['seed']),
      levelNumber: _asInt(json['levelNumber']),
      safeRow: _asInt(json['safeRow']),
      safeCol: _asInt(json['safeCol']),
      hostId: json['hostId'] as String,
      guestId: guest is String && guest.isNotEmpty ? guest : null,
      round: json['round'] is num ? (json['round'] as num).round() : 0,
    );
  }
}

/// Ortak tahtadaki tek hamle. İki oyuncu da aynı listeyi aynı sırayla uygular.
class DuelMove {
  const DuelMove({
    required this.id,
    required this.playerId,
    required this.action,
    required this.row,
    required this.col,
  });

  final String id;
  final String playerId;

  /// `reveal`, `flag` veya `chord`.
  final String action;
  final int row;
  final int col;

  Map<String, Object> toJson() {
    return {
      'playerId': playerId,
      'action': action,
      'row': row,
      'col': col,
    };
  }

  static DuelMove fromEntry(String id, Map<String, dynamic> json) {
    return DuelMove(
      id: id,
      playerId: json['playerId'] as String,
      action: json['action'] as String? ?? 'reveal',
      row: _asInt(json['row']),
      col: _asInt(json['col']),
    );
  }
}

class DuelChatMessage {
  const DuelChatMessage({
    required this.id,
    required this.playerId,
    required this.text,
  });

  final String id;
  final String playerId;
  final String text;

  Map<String, Object> toJson() {
    return {
      'playerId': playerId,
      'text': text,
    };
  }

  static DuelChatMessage fromEntry(String id, Map<String, dynamic> json) {
    return DuelChatMessage(
      id: id,
      playerId: json['playerId'] as String? ?? '',
      text: json['text'] as String? ?? '',
    );
  }
}

class DuelSnapshot {
  const DuelSnapshot({
    required this.setup,
    required this.moves,
    this.messages = const [],
    this.rematchIds = const {},
  });

  final DuelSetup setup;
  final List<DuelMove> moves;
  final List<DuelChatMessage> messages;
  final Set<String> rematchIds;

  bool rematchReady() {
    final guest = setup.guestId;
    if (guest == null || guest.isEmpty) return false;
    return rematchIds.contains(setup.hostId) && rematchIds.contains(guest);
  }
}

/// Hamleyi ortak tahtaya yazar. Mayın veya yanlış bayrakta hamle sahibi kaybeder.
MoveResult applyDuelMove(BoardController board, DuelMove move) {
  return switch (move.action) {
    'flag' => board.toggleFlag(move.row, move.col, loseOnWrong: true),
    'chord' => board.chord(move.row, move.col),
    _ => board.reveal(move.row, move.col),
  };
}

/// Orta kareye en yakın oynanabilir hücre. İki taraf da aynı hesabı yapar.
(int, int) duelSafeCell(LevelConfig config) {
  final row = config.rows ~/ 2;
  final col = config.cols ~/ 2;
  if (config.isCellActive(row, col)) return (row, col);
  for (var radius = 1; radius < config.rows + config.cols; radius++) {
    for (var r = row - radius; r <= row + radius; r++) {
      for (var c = col - radius; c <= col + radius; c++) {
        if (config.isCellActive(r, c)) return (r, c);
      }
    }
  }
  throw StateError('Düello tahtasında oynanabilir kare yok.');
}

String normalizeDuelCode(String code) => code.trim().toUpperCase();

String verdictTitle(DuelVerdict verdict, {LossReason? reason}) {
  if (verdict == DuelVerdict.won) return 'Kazandın';
  if (reason == LossReason.wrongFlag) return 'Yanlış bayrak';
  return 'Mayına bastın';
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  throw const FormatException('Düello odasında sayı bekleniyordu.');
}
