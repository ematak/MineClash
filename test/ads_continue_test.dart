import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/ads/ads.dart';
import 'package:mineclash/ads/ads_ids.dart';
import 'package:mineclash/ads/fake_ads_service.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';
import 'package:mineclash/ui/shop_screen.dart';

void main() {
  test('çift bölümde interstitial, tekte yok', () {
    expect(Ads.shouldOfferLevelInterstitial(1), isFalse);
    expect(Ads.shouldOfferLevelInterstitial(2), isTrue);
    expect(Ads.shouldOfferLevelInterstitial(10), isTrue);
  });

  test('Android ve iOS production / test kimlikleri doğru', () {
    expect(
      AdsIds.androidAppId,
      'ca-app-pub-6425907894199062~6624370556',
    );
    expect(
      AdsIds.iosAppId,
      'ca-app-pub-6425907894199062~3579404814',
    );
    expect(
      AdsIds.androidInterstitialFor(release: true),
      'ca-app-pub-6425907894199062/3483201895',
    );
    expect(
      AdsIds.androidRewardedFor(release: true),
      'ca-app-pub-6425907894199062/7042126772',
    );
    expect(
      AdsIds.iosInterstitialFor(release: true),
      'ca-app-pub-6425907894199062/1148682595',
    );
    expect(
      AdsIds.iosRewardedFor(release: true),
      'ca-app-pub-6425907894199062/6053972022',
    );
    expect(
      AdsIds.androidInterstitialFor(release: false),
      AdsIds.androidInterstitialTest,
    );
    expect(
      AdsIds.androidRewardedFor(release: false),
      AdsIds.androidRewardedTest,
    );
    expect(
      AdsIds.iosInterstitialFor(release: false),
      AdsIds.iosInterstitialTest,
    );
    expect(
      AdsIds.iosRewardedFor(release: false),
      AdsIds.iosRewardedTest,
    );
  });

  test('interstitial false olsa bile fail-soft true değil', () async {
    final ads = FakeAdsService()..interstitialResult = false;
    expect(await ads.showInterstitial(), isFalse);
    expect(ads.interstitialCalls, 1);
  });

  test('ödül false ise mağaza altın eklemez', () async {
    final ads = FakeAdsService()..rewardedResult = false;
    final progress = CampaignProgress(gold: 10);
    final ok = await ads.showRewardedTimes(1);
    expect(ok, isFalse);
    expect(ads.rewardedCalls, 1);
    // ShopScreen yalnızca ok==true iken buyGold çağırır.
    if (ok) progress.buyGold(50);
    expect(progress.gold, 10);
  });

  testWidgets('ödül callback yoksa mağaza altın vermez', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ads = FakeAdsService()..rewardedResult = false;
    final progress = CampaignProgress(gold: 10);

    await tester.pumpWidget(
      MaterialApp(
        home: ShopScreen(progress: progress, ads: ads),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('shop-buy-gold-ads-1')));
    await tester.pumpAndSettle();

    expect(ads.rewardedCalls, greaterThan(0));
    expect(progress.gold, 10);
    expect(find.textContaining('Reklam tamamlanmadı'), findsOneWidget);
  });

  test('mayına bastıktan sonra revive kareyi kapalı bırakır', () {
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
    expect(board.cellAt(1, 1)!.isRevealed, isTrue);
    expect(
      board.cells
          .where((cell) => cell.isMine && (cell.row != 1 || cell.col != 1))
          .every((cell) => !cell.isRevealed),
      isTrue,
    );
    expect(board.reviveFromMine(), isTrue);
    expect(board.isOver, isFalse);
    expect(board.cellAt(1, 1)!.isBusted, isFalse);
    expect(board.cellAt(1, 1)!.isRevealed, isFalse);
    expect(board.cellAt(1, 1)!.isMine, isTrue);
    expect(board.remainingMines, 1);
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

    expect(find.text('Mayına bastınız'), findsOneWidget);
    expect(find.byKey(const ValueKey('continue-ad')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('continue-ad')));
    await tester.pump();
    await tester.pump();

    expect(ads.rewardedCalls, 1);
    expect(board.isOver, isFalse);
    expect(find.text('Mayına bastınız'), findsNothing);
  });
}
