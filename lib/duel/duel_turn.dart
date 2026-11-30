import 'package:mineclash/mineclash.dart';

import 'duel_models.dart';

/// Hafif alaylı, saygı sınırında kalan sıra sözleri.
const List<String> duelQuips = [
  'İşte şimdi işin bitti',
  'Köşeye sıkıştın',
  'Bu kadar emin olma',
  'Nefesini tut',
  'Parmakların terledi mi',
  'Sakin ol, tahta seni izliyor',
  'Bir yanlış kare yeter',
  'Bayrağın yerinde mi, emin misin',
  'Rakibin gülümsüyor',
  'Bu hamle kolay olmayacak',
  'Dikkat, etraf kalabalık',
  'Cesaretin varsa aç',
  'Acele eden mayına basar',
  'Tahta senden yana değil',
  'Şimdi düşünme vakti',
  'Küçük bir hata, büyük bir ses',
];

/// Çift sayıda kabul edilen hamlede odayı kuran oynar.
String duelActorId(DuelSetup setup, int accepted) {
  if (accepted.isEven) return setup.hostId;
  final guest = setup.guestId;
  if (guest == null || guest.isEmpty) return setup.hostId;
  return guest;
}

/// Rakibin baktığı son kare. Yerel hamleler sayılmaz.
(int, int)? rivalGhost(List<DuelMove> moves, String playerId) {
  for (final move in moves.reversed) {
    if (move.playerId != playerId) return (move.row, move.col);
  }
  return null;
}

/// Aynı hamle kimliği iki cihazda da aynı sözü seçer.
String duelQuipFor(String moveId) {
  var hash = 0;
  for (final unit in moveId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return duelQuips[hash % duelQuips.length];
}

/// Hamle bu tahtada gerçekten bir şey değiştirir mi.
bool duelActionFits(BoardController board, String action, int row, int col) {
  if (board.isOver) return false;
  final cell = board.cellAt(row, col);
  if (cell == null || !cell.isPlayable) return false;
  return switch (action) {
    'flag' => !cell.isRevealed,
    'chord' => _chordFits(board, cell),
    _ => !cell.isRevealed && !cell.isFlagged,
  };
}

bool _chordFits(BoardController board, CellModel cell) {
  if (!cell.isRevealed || cell.isMine || cell.adjacentMines <= 0) return false;
  var flags = 0;
  var targets = 0;
  for (final (dr, dc) in BoardGeometry.deltas) {
    final neighbor = board.cellAt(cell.row + dr, cell.col + dc);
    if (neighbor == null || !neighbor.isPlayable) continue;
    if (neighbor.isFlagged || neighbor.isBusted) flags++;
    if (!neighbor.isRevealed && !neighbor.isFlagged) targets++;
  }
  return flags == cell.adjacentMines && targets > 0;
}

/// Ortak hamle listesini sıra kuralıyla uygular.
class DuelPlay {
  DuelPlay(this.setup)
      : board = BoardController(config: setup.config, seed: setup.seed) {
    board.shareLayout(safeRow: setup.safeRow, safeCol: setup.safeCol);
  }

  final DuelSetup setup;
  final BoardController board;
  final List<String> ids = [];
  final Map<String, int> scores = {};
  var accepted = 0;
  String? loserId;
  String? quip;

  bool extendsPrefix(List<DuelMove> moves) {
    if (ids.length > moves.length) return false;
    for (var index = 0; index < ids.length; index++) {
      if (moves[index].id != ids[index]) return false;
    }
    return true;
  }

  MoveResult take(DuelMove move) {
    ids.add(move.id);
    if (board.isOver || move.playerId != duelActorId(setup, accepted)) {
      return MoveResult.ignored;
    }
    final before = _safeOpened();
    final result = applyDuelMove(board, move);
    if (result == MoveResult.ignored) return result;
    accepted++;
    quip = duelQuipFor(move.id);
    if (result == MoveResult.lostMine) {
      loserId = move.playerId;
    } else {
      final gained = _safeOpened() - before;
      if (gained > 0) {
        scores[move.playerId] = (scores[move.playerId] ?? 0) + gained;
      }
    }
    return result;
  }

  int _safeOpened() {
    var count = 0;
    for (final cell in board.cells) {
      if (cell.isRevealed && !cell.isMine) count++;
    }
    return count;
  }
}

/// Tahta mayınsız biterse yüksek puan kazanır. Eşitlik berabere kalır.
String duelClearTitle(int mine, int theirs) {
  final points = '$mine–$theirs';
  if (mine > theirs) return 'Kazandın · $points';
  if (theirs > mine) return 'Rakip kazandı · $points';
  return 'Berabere · $points';
}
