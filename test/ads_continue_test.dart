import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/ads/ads.dart';
import 'package:mineclash/ads/fake_ads_service.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';

void main() {
  test('çift bölümde interstitial, tekte yok', () {
    expect(Ads.shouldOfferLevelInterstitial(1), isFalse);
    expect(Ads.shouldOfferLevelInterstitial(2), isTrue);
    expect(Ads.shouldOfferLevelInterstitial(10), isTrue);
  });

  test('mayına bastıktan sonra revive kraterle devam eder', () {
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

    expect(board.reveal(1, 1), MoveResult.lostMine);
    expect(board.isOver, isTrue);
    expect(board.reviveFromMine(), isTrue);
    expect(board.isOver, isFalse);
    expect(board.cellAt(1, 1)!.isBusted, isTrue);
    expect(board.cellAt(1, 1)!.isRevealed, isTrue);
    expect(board.remainingMines, 0);
  });

  testWidgets('mayın sonrası reklamla devam eder', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
    final ads = FakeAdsService();

    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          controller: board,
          progress: CampaignProgress(gold: 200),
          ads: ads,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();

    expect(find.text('Mayına basıldı'), findsOneWidget);
    expect(find.byKey(const ValueKey('continue-ad')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('continue-ad')));
    await tester.pump();
    await tester.pump();

    expect(ads.rewardedCalls, 1);
    expect(board.isOver, isFalse);
    expect(find.text('Mayına basıldı'), findsNothing);
  });
}
