import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/duel/duel_models.dart';
import 'package:mineclash/duel/duel_turn.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';
import 'package:mineclash/ui/ghost_cursor.dart';
import 'package:mineclash/ui/mine_board.dart';

void main() {
  test('imha refleksi doğru aralıkta mayını bayraklar', () {
    final board = _ready(mines: {(0, 0), (0, 1)});
    board.offerDefuse = true;

    expect(board.reveal(0, 0), MoveResult.defuse);
    expect(board.isOver, isFalse);
    expect(board.pendingDefuse, (0, 0));
    board.tick(const Duration(seconds: 5));
    expect(board.elapsed, Duration.zero);

    expect(board.settleDefuse(0, 0, saved: true), MoveResult.updated);
    expect(board.cellAt(0, 0)!.isDefused, isTrue);
    expect(board.cellAt(0, 0)!.isFlagged, isTrue);
    expect(board.hasUsedDefuse, isTrue);
    expect(board.isOver, isFalse);

    expect(board.reveal(0, 1), MoveResult.lostMine);
    expect(board.lossReason, LossReason.mine);
  });

  test('yanlış anda basılan imha oyunu bitirir', () {
    final board = _ready(mines: {(1, 1)});
    board.offerDefuse = true;

    expect(board.reveal(1, 1), MoveResult.defuse);
    expect(board.settleDefuse(1, 1, saved: false), MoveResult.lostMine);
    expect(board.cellAt(1, 1)!.isRevealed, isTrue);
    expect(board.hasUsedDefuse, isTrue);
  });

  test('geniş açılış ortaya 5×5 açar', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 7,
    );
    expect(board.openWideStart(), isNot(MoveResult.lostMine));
    expect(board.isFirstClick, isFalse);
    final midRow = board.config.rows ~/ 2;
    final midCol = board.config.cols ~/ 2;
    for (var row = midRow - 2; row <= midRow + 2; row++) {
      for (var col = midCol - 2; col <= midCol + 2; col++) {
        final cell = board.cellAt(row, col);
        if (cell == null || !cell.isPlayable) continue;
        expect(cell.isMine, isFalse, reason: '($row,$col)');
        expect(cell.isRevealed, isTrue, reason: '($row,$col)');
      }
    }
  });

  test('geniş açılış ilk çevreyi bir kare büyütür', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 7,
    );
    board.armPerk(PreGamePerk.wideOpening);
    expect(board.reveal(3, 3), isNot(MoveResult.lostMine));

    for (var row = 1; row <= 5; row++) {
      for (var col = 1; col <= 5; col++) {
        final cell = board.cellAt(row, col)!;
        expect(cell.isMine, isFalse, reason: '($row,$col)');
        expect(cell.isRevealed, isTrue, reason: '($row,$col)');
      }
    }
  });

  test('otomatik keşif iki mayını bayraklar', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 2,
    );
    board.armPerk(PreGamePerk.autoScout);
    board.reveal(3, 3);

    expect(
      board.cells.where((cell) => cell.isMine && cell.isFlagged).length,
      2,
    );
  });

  test('balon altındaki açılış kombo puanını ikiye katlar', () {
    final doubled = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 5,
    );
    doubled.comboFactor = 2;
    doubled.reveal(3, 3);

    final plain = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 5,
    );
    plain.reveal(3, 3);

    expect(doubled.comboPoints, plain.comboPoints * 2);
  });

  test('istanbul tahtası kendi kendine kare açmaz', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 3,
    );
    board.regionModifier = RegionModifier.bosphorusWind;
    board.reveal(3, 3);
    final opened = board.revealedSafeCount;

    board.tick(const Duration(seconds: 20));
    expect(board.revealedSafeCount, opened);
  });

  test('hayalet rakibin son karesini seçer', () {
    const moves = [
      DuelMove(id: '1', playerId: 'host', action: 'reveal', row: 1, col: 1),
      DuelMove(id: '2', playerId: 'guest', action: 'flag', row: 4, col: 2),
      DuelMove(id: '3', playerId: 'host', action: 'reveal', row: 0, col: 3),
    ];

    expect(rivalGhost(moves, 'host'), (4, 2));
    expect(rivalGhost(moves, 'guest'), (0, 3));
    expect(rivalGhost(const [], 'host'), isNull);
  });

  testWidgets('daralan halka yeşil aralıkta mayını söndürür', (tester) async {
    final board = _ready(mines: {(0, 0)});
    board.offerDefuse = true;
    await tester.pumpWidget(MaterialApp(home: GameScreen(controller: board)));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();

    expect(find.byKey(const ValueKey('defuse-overlay')), findsOneWidget);
    expect(find.text('Yeşil halkada dokun'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Şimdi dokun'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('defuse-overlay')));
    await tester.pump();

    expect(board.cellAt(0, 0)!.isDefused, isTrue);
    expect(board.isOver, isFalse);
    expect(find.byKey(const ValueKey('defuse-overlay')), findsNothing);
  });

  testWidgets('boss bölümü yetenek seçmeden açılır', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 10)),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('perk-sheet')), findsNothing);
    expect(find.text('Kombo Ustası'), findsNothing);
    expect(find.byKey(const ValueKey('cell-0-0')), findsOneWidget);
  });

  testWidgets('istanbul rüzgarı ve kapadokya balonu tahtada durur', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 1)),
    );
    await tester.pump();
    expect(find.text('Boğaz rüzgarı'), findsNothing);
    expect(find.byKey(const ValueKey('wind-traces')), findsNothing);
    expect(find.byKey(const ValueKey('balloon-shadow')), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 12)),
    );
    await tester.pump();
    expect(find.text('Balon gölgesi'), findsNothing);
    expect(find.byKey(const ValueKey('balloon-shadow')), findsNothing);
  });

  testWidgets('hayalet imleç kareye 300 ms kayar', (tester) async {
    final board = _ready(mines: {(0, 0)});
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(controller: board, ghostCell: (1, 2)),
      ),
    );
    await tester.pump();

    expect(find.byType(GhostCursorWidget), findsOneWidget);
    final glow = tester.widget<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(glow.duration, const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('ghost-cursor')), findsOneWidget);
  });

  test('geniş açılış köşede tahtanın dışına taşmaz', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 11,
    );
    expect(board.armWideOpening(), isTrue);
    expect(board.reveal(0, 0), isNot(MoveResult.lostMine));
    expect(board.cellAt(0, 0)!.isMine, isFalse);
    expect(board.cellAt(0, 0)!.isRevealed, isTrue);
    expect(board.armWideOpening(), isFalse);
    for (final cell in board.cells) {
      expect(cell.row, inInclusiveRange(0, board.config.rows - 1));
      expect(cell.col, inInclusiveRange(0, board.config.cols - 1));
    }
  });

  test('mayın keşfi kalan mayından fazlasını bayraklamaz', () {
    final one = _ready(mines: {(1, 1)});
    expect(one.remainingMines, 1);
    expect(one.discoverMines(), 1);
    expect(one.cellAt(1, 1)!.isFlagged, isTrue);
    expect(one.remainingMines, 0);
    expect(one.discoverMines(), 0);

    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 9,
    );
    expect(board.discoverMines(), 2);
    expect(board.reveal(2, 2), isNot(MoveResult.lostMine));
    expect(
      board.cells.where((cell) => cell.isMine && cell.isFlagged).length,
      2,
    );
    expect(board.takeDiscoveries(), hasLength(2));
  });

  testWidgets('başlık geçilen bölümün ilçesine döner', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          levelNumber: 12,
          title: 'Kadıköy',
          caption: 'İstanbul · İskele kalabalığı',
          progress: CampaignProgress(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Göreme'), findsOneWidget);
    expect(find.text('Kapadokya · Vadiye inen patika'), findsOneWidget);
    expect(find.text('Kadıköy'), findsNothing);
  });

  testWidgets('güç çubuğu stok yoksa altınla kullanır', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final progress = CampaignProgress(gold: 200);
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(levelNumber: 1, progress: progress),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('perk-dock-wide')), findsOneWidget);
    expect(find.byKey(const ValueKey('perk-dock-scout')), findsOneWidget);
    expect(find.text('200\$'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('perk-dock-wide')));
    await tester.pump();
    expect(
      find.text('Ortadaki kareler 5×5 kendiliğinden güvenli açılır.'),
      findsOneWidget,
    );
    expect(progress.gold, 200);

    await tester.tap(find.byKey(const ValueKey('perk-confirm')));
    await tester.pump();
    expect(find.text('100\$'), findsWidgets);
    expect(find.text('İlk dokunduğun kare 5×5 açılacak'), findsNothing);
    expect(progress.gold, 100);
    final opened = tester.widget<MineBoard>(find.byType(MineBoard)).controller;
    expect(opened.isFirstClick, isFalse);
    expect(
      opened.cells.where((cell) => cell.isRevealed && cell.isSafe).length,
      greaterThan(0),
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('perk-dock-wide')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('perk-dock-scout')));
    await tester.pump();
    expect(find.text('İki gizli mayın bayraklanır.'), findsOneWidget);
    expect(progress.gold, 100);

    await tester.tap(find.byKey(const ValueKey('perk-confirm')));
    await tester.pump();
    expect(find.text('0\$'), findsOneWidget);
    expect(progress.gold, 0);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    final board = tester.widget<MineBoard>(find.byType(MineBoard)).controller;
    expect(
      board.cells.where((cell) => cell.isMine && cell.isFlagged).length,
      2,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('scout-glow-'),
      ),
      findsNWidgets(2),
    );

    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('scout-glow-'),
      ),
      findsNothing,
    );
    expect(
      board.cells.where((cell) => cell.isMine && cell.isFlagged).length,
      2,
    );
  });
}

BoardController _ready({required Set<(int, int)> mines}) {
  const rows = 3;
  const cols = 3;
  final board = List.generate(rows, (row) {
    return List.generate(cols, (col) {
      return CellModel(
        row: row,
        col: col,
        isMine: mines.contains((row, col)),
      );
    });
  });
  BoardGeometry.recalculateAdjacency(board);
  return BoardController(
    config: LevelConfig(
      levelNumber: 1,
      rows: rows,
      cols: cols,
      mineCount: mines.length,
      targetTimeSeconds: 90,
    ),
    board: board,
    minesReady: true,
    seed: 1,
  );
}
