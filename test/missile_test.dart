import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/board_motion.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';
import 'package:mineclash/ui/missile_overlay.dart';
import 'package:mineclash/ui/shop_screen.dart';

void main() {
  BoardController armed() {
    CellModel cell(int row, int col, {bool mine = false}) {
      return CellModel(row: row, col: col, isMine: mine);
    }

    final board = [
      [cell(0, 0, mine: true), cell(0, 1), cell(0, 2)],
      [cell(1, 0), cell(1, 1, mine: true), cell(1, 2)],
      [cell(2, 0), cell(2, 1), cell(2, 2)],
    ];
    BoardGeometry.recalculateAdjacency(board);
    return BoardController(
      config: LevelConfig(
        levelNumber: 1,
        rows: 3,
        cols: 3,
        mineCount: 2,
        targetTimeSeconds: 30,
      ),
      board: board,
      minesReady: true,
      seed: 1,
    );
  }

  test('füze mayını krater yapar, komşuyu açar ve diğer mayını bayraklar', () {
    final board = armed();
    expect(board.remainingMines, 2);

    final result = board.deployMineMissile(1, 1);

    expect(result, MoveResult.won);
    expect(board.isWon, isTrue);
    expect(board.lossReason, isNull);
    final crater = board.cellAt(1, 1)!;
    expect(crater.isBusted, isTrue);
    expect(crater.isRevealed, isTrue);
    expect(crater.isFlagged, isFalse);
    final other = board.cellAt(0, 0)!;
    expect(other.isFlagged, isTrue);
    expect(other.isRevealed, isFalse);
    expect(other.isBusted, isFalse);
    expect(board.cellAt(2, 2)!.isRevealed, isTrue);
    expect(board.remainingMines, 0);
    expect(board.missileAt, (1, 1));
  });

  test('krater çözülmüş mayın sayılır ve sayı komşuları açar', () {
    CellModel cell(int row, int col, {bool mine = false}) {
      return CellModel(row: row, col: col, isMine: mine);
    }

    final grid = [
      [cell(0, 0), cell(0, 1), cell(0, 2)],
      [cell(1, 0), cell(1, 1, mine: true), cell(1, 2)],
      [cell(2, 0), cell(2, 1), cell(2, 2)],
    ];
    BoardGeometry.recalculateAdjacency(grid);
    final board = BoardController(
      config: LevelConfig(
        levelNumber: 1,
        rows: 3,
        cols: 3,
        mineCount: 1,
        targetTimeSeconds: 30,
      ),
      board: grid,
      minesReady: true,
      seed: 1,
    );
    board.reveal(0, 0);
    final mine = board.cellAt(1, 1)!;
    mine.isRevealed = true;
    mine.isBusted = true;

    expect(board.cellAt(0, 1)!.isRevealed, isFalse);
    expect(board.chord(0, 0), isNot(MoveResult.ignored));
    expect(board.cellAt(0, 1)!.isRevealed, isTrue);
    expect(board.cellAt(1, 0)!.isRevealed, isTrue);
  });

  test('mayın dizilmeden füze ateşlenmez', () {
    final board = BoardController(
      config: LevelGenerator.forLevel(1),
      seed: 2,
    );

    expect(board.aimMineMissile(), isNull);
    expect(board.deployMineMissile(0, 0), MoveResult.ignored);
    expect(board.isOver, isFalse);
  });

  test('füze 75\$ karşılığı stoklanır ve kullanınca düşer', () {
    final progress = CampaignProgress(gold: 225);

    expect(progress.buyMissile(), isTrue);
    expect(progress.buyMissile(), isTrue);
    expect(progress.buyMissile(), isTrue);
    expect(progress.gold, 0);
    expect(progress.missiles, 3);
    expect(progress.buyMissile(), isFalse);

    expect(progress.takeMissile(), isTrue);
    expect(progress.missiles, 2);
    expect(progress.takeMissile(), isTrue);
    expect(progress.missiles, 1);
  });

  testWidgets('mağaza füze kartını satar', (tester) async {
    final progress = CampaignProgress(gold: 75);
    await tester.pumpWidget(
      MaterialApp(home: ShopScreen(progress: progress)),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('shop-buy-mineMissile')));
    await tester.pump();

    expect(progress.missiles, 1);
    expect(find.text('Stok 1'), findsOneWidget);
  });

  testWidgets('ışık izi 350 ms sonra çarpar', (tester) async {
    final impacts = <int>[];
    final boardKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            SizedBox(key: boardKey, width: 240, height: 240),
            MissileStrikeOverlay(
              boardKey: boardKey,
              row: 1,
              col: 1,
              onImpact: () => impacts.add(1),
              onFinished: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('missile-overlay')), findsOneWidget);
    expect(impacts, isEmpty);

    await tester.pump(const Duration(milliseconds: 340));
    expect(impacts, isEmpty);

    await tester.pump(const Duration(milliseconds: 20));
    expect(impacts, [1]);
  });

  testWidgets('kampanya çubuğu füze stokunu gösterir', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          levelNumber: 1,
          progress: CampaignProgress(missiles: 2),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mayın Füzesi · 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('missile-bar')), findsOneWidget);
  });

  testWidgets('füze krateri çevredeki sayıyı pasifleştirir', (tester) async {
    CellModel cell(int row, int col, {bool mine = false}) {
      return CellModel(row: row, col: col, isMine: mine);
    }

    final grid = [
      [cell(0, 0), cell(0, 1), cell(0, 2)],
      [cell(1, 0, mine: true), cell(1, 1, mine: true), cell(1, 2)],
      [cell(2, 0), cell(2, 1), cell(2, 2)],
    ];
    BoardGeometry.recalculateAdjacency(grid);
    final board = BoardController(
      config: LevelConfig(
        levelNumber: 1,
        rows: 3,
        cols: 3,
        mineCount: 2,
        targetTimeSeconds: 30,
      ),
      board: grid,
      minesReady: true,
      seed: 1,
    );

    Future<void> show() {
      return tester.pumpWidget(
        MaterialApp(home: GameScreen(controller: board)),
      );
    }

    await show();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump(const Duration(milliseconds: 200));

    AnimatedOpacity digit() {
      return tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('digit-0-0')),
      );
    }

    expect(digit().opacity, 1);

    board.deployMineMissile(1, 1);
    await show();
    await tester.pump();

    expect(board.cellAt(1, 1)!.isBusted, isTrue);
    expect(board.cellAt(1, 0)!.isFlagged, isTrue);
    expect(digit().opacity, BoardMotion.satisfiedOpacity);
  });
}
