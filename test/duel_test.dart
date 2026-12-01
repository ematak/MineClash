import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/duel/duel_match.dart';
import 'package:mineclash/duel/duel_models.dart';
import 'package:mineclash/duel/duel_turn.dart';
import 'package:mineclash/duel/firebase_event_parser.dart';
import 'package:mineclash/duel/memory_duel_backend.dart';
import 'package:mineclash/mineclash.dart';

void main() {
  test('aynı seed ve güvenli kare aynı mayınları dizer', () {
    final config = LevelGenerator.forLevel(8);
    final safe = duelSafeCell(config);
    final left = BoardController(config: config, seed: 42);
    final right = BoardController(config: config, seed: 42);
    left.shareLayout(safeRow: safe.$1, safeCol: safe.$2);
    right.shareLayout(safeRow: safe.$1, safeCol: safe.$2);

    expect(_mines(left), _mines(right));
    expect(_mines(left), isNotEmpty);

    final other = BoardController(config: config, seed: 99);
    other.shareLayout(safeRow: safe.$1, safeCol: safe.$2);
    expect(_mines(other), isNot(_mines(left)));
  });

  test('iki oyuncu aynı hamle listesini paylaşır ve mayına basan kaybeder',
      () async {
    final hub = MemoryDuelHub();
    final host = await DuelMatch.host(MemoryDuelBackend(hub: hub));
    final guest = await DuelMatch.join(
      MemoryDuelBackend(hub: hub),
      host.setup.code.toLowerCase(),
    );
    await Future<void>.delayed(Duration.zero);
    expect(host.isLive, isTrue);
    expect(guest.setup.seed, host.setup.seed);

    final probe = _board(host);
    final mine = probe.cells.firstWhere((cell) => cell.isMine);
    guest.sendAction('reveal', host.setup.safeRow, host.setup.safeCol);
    await Future<void>.delayed(const Duration(milliseconds: 2));
    host.sendAction('reveal', host.setup.safeRow, host.setup.safeCol);
    await Future<void>.delayed(const Duration(milliseconds: 2));
    guest.sendAction('reveal', mine.row, mine.col);
    await Future<void>.delayed(Duration.zero);

    expect(host.moves, hasLength(3));
    expect(duelActorId(host.setup, 0), host.playerId);
    expect(duelQuipFor(host.moves[1].id), duelQuipFor(host.moves[1].id));

    final shared = DuelPlay(host.setup);
    for (final move in host.moves) {
      shared.take(move);
    }
    expect(shared.accepted, 2);
    expect(shared.loserId, guest.playerId);
    expect(shared.scores[host.playerId], greaterThan(0));
    expect(shared.scores[guest.playerId], isNull);
    expect(duelClearTitle(4, 2), 'Kazandın · 4–2');
    expect(duelClearTitle(2, 4), 'Rakip kazandı · 2–4');
    expect(duelClearTitle(3, 3), 'Berabere · 3–3');
    expect(duelQuips, contains(shared.quip));
    expect(verdictTitle(DuelVerdict.won), 'Kazandın');
    expect(verdictTitle(DuelVerdict.lost), 'Mayına bastın');
    expect(
      verdictTitle(DuelVerdict.lost, reason: LossReason.wrongFlag),
      'Yanlış bayrak',
    );

    await host.close();
    await guest.close();
  });

  test('düelloda mayın olmayan kareye bayrak koyan yanar, rakip kazanır',
      () async {
    final hub = MemoryDuelHub();
    final host = await DuelMatch.host(MemoryDuelBackend(hub: hub));
    final guest = await DuelMatch.join(
      MemoryDuelBackend(hub: hub),
      host.setup.code.toLowerCase(),
    );
    await Future<void>.delayed(Duration.zero);

    final probe = _board(host);
    final safe = probe.cells.firstWhere(
      (cell) =>
          !cell.isMine &&
          (cell.row != host.setup.safeRow || cell.col != host.setup.safeCol),
    );

    host.sendAction('flag', safe.row, safe.col);
    await Future<void>.delayed(Duration.zero);

    final shared = DuelPlay(host.setup);
    for (final move in host.moves) {
      shared.take(move);
    }
    expect(shared.accepted, 1);
    expect(shared.loserId, host.playerId);
    expect(shared.board.lossReason, LossReason.wrongFlag);
    expect(shared.board.isOver, isTrue);

    // Doğru mayına bayrak hâlâ güvenli.
    final solo = _board(host);
    final mine = solo.cells.firstWhere((cell) => cell.isMine);
    expect(solo.toggleFlag(mine.row, mine.col, loseOnWrong: true),
        MoveResult.updated);
    expect(solo.isOver, isFalse);

    await host.close();
    await guest.close();
  });

  test('firebase akışı ortak hamleyi odaya yazar', () {
    const code = 'ABCDE';
    final parser = FirebaseEventParser();
    DuelSnapshot? last;
    for (final line in '''
event: put
data: {"path":"/","data":{"seed":7,"levelNumber":8,"safeRow":4,"safeCol":4,"hostId":"host","guestId":"guest"}}

event: patch
data: {"path":"/moves/0001-guest-1","data":{"playerId":"guest","action":"reveal","row":1,"col":2}}

'''
        .split('\n')) {
      last = parser.addLine(line.trimRight(), code: code) ?? last;
    }

    expect(last, isNotNull);
    expect(last!.setup.seed, 7);
    expect(last.setup.isLive, isTrue);
    expect(last.moves, hasLength(1));
    expect(last.moves.single.playerId, 'guest');
    expect(last.moves.single.action, 'reveal');
    expect(last.moves.single.row, 1);
    expect(last.moves.single.col, 2);
  });

  test('iki rövanş oyu tahtayı sıfırlar, mesaj odada kalır', () async {
    final hub = MemoryDuelHub();
    final host = await DuelMatch.host(MemoryDuelBackend(hub: hub));
    final guest = await DuelMatch.join(
      MemoryDuelBackend(hub: hub),
      host.setup.code,
    );
    await Future<void>.delayed(Duration.zero);
    final firstSeed = host.setup.seed;
    host.sendAction('reveal', host.setup.safeRow, host.setup.safeCol);
    await Future<void>.delayed(Duration.zero);
    guest.sendChat('merhaba');
    await Future<void>.delayed(Duration.zero);

    host.voteRematch();
    await Future<void>.delayed(Duration.zero);
    expect(host.setup.seed, firstSeed);
    expect(host.wantsRematch, isTrue);
    expect(guest.rematchIds, contains(host.playerId));

    guest.voteRematch();
    await Future<void>.delayed(Duration.zero);

    expect(host.setup.seed, isNot(firstSeed));
    expect(host.setup.seed, guest.setup.seed);
    expect(host.setup.round, 1);
    expect(host.moves, isEmpty);
    expect(host.rematchIds, isEmpty);
    expect(host.messages.single.text, 'merhaba');
    expect(guest.messages.single.playerId, guest.playerId);

    await host.close();
    await guest.close();
  });
}

BoardController _board(DuelMatch match) {
  final board = BoardController(
    config: match.setup.config,
    seed: match.setup.seed,
  );
  board.shareLayout(
    safeRow: match.setup.safeRow,
    safeCol: match.setup.safeCol,
  );
  return board;
}

Set<String> _mines(BoardController board) {
  return {
    for (final cell in board.cells)
      if (cell.isMine) '${cell.row}:${cell.col}',
  };
}
