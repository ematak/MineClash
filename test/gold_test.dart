import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/ads/fake_ads_service.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';
import 'package:mineclash/ui/mine_board.dart';
import 'package:mineclash/ui/shop_screen.dart';

void main() {
  test('ilk geçiş altın verir, aynı bölüm tekrar vermez', () async {
    final progress = CampaignProgress();

    await progress.recordWin(1, 2);
    expect(progress.gold, 25);

    await progress.recordWin(1, 3);
    expect(progress.gold, 25);

    await progress.recordWin(5, 1);
    expect(progress.gold, 75);

    await progress.recordWin(10, 1);
    expect(progress.gold, 175);
  });

  test('altın özellik alır ve stoktan bir kez düşer', () {
    final progress = CampaignProgress(gold: 50);

    expect(progress.buy(PreGamePerk.wideOpening), isFalse);
    expect(progress.gold, 50);

    progress.buyGold(100);
    expect(progress.gold, 150);
    expect(progress.buy(PreGamePerk.wideOpening), isTrue);
    expect(progress.gold, 50);
    expect(progress.stockOf(PreGamePerk.wideOpening), 1);

    expect(progress.take(PreGamePerk.wideOpening), isTrue);
    expect(progress.stockOf(PreGamePerk.wideOpening), 0);
    expect(progress.take(PreGamePerk.wideOpening), isFalse);
  });

  testWidgets('atölye bakiyeyle özellik satar', (tester) async {
    final progress = CampaignProgress();
    final ads = FakeAdsService();
    await tester.pumpWidget(
      MaterialApp(home: ShopScreen(progress: progress, ads: ads)),
    );
    await tester.pump();

    expect(find.text('0\$'), findsOneWidget);
    expect(find.text('1 reklam'), findsOneWidget);
    expect(find.text('2 reklam'), findsOneWidget);
    expect(find.text('3 reklam'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('shop-buy-wideOpening')),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('shop-buy-gold-ads-2')));
    await tester.pump();
    await tester.pump();
    expect(ads.rewardedCalls, 2);
    expect(progress.gold, 120);

    await tester.tap(find.byKey(const ValueKey('shop-buy-gold-ads-1')));
    await tester.pump();
    await tester.pump();
    expect(progress.gold, 170);

    await tester.tap(find.byKey(const ValueKey('shop-buy-wideOpening')));
    await tester.pump();

    expect(progress.gold, 70);
    expect(find.text('Stok 1'), findsOneWidget);
  });

  testWidgets('satın alınan özellik stoktan kullanılır', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final progress = CampaignProgress(
      stock: {PreGamePerk.wideOpening: 1},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(levelNumber: 1, progress: progress),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('perk-dock-wide')));
    await tester.pump();
    expect(find.text('Stoktan kullanılır'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('perk-confirm')));
    await tester.pump();

    expect(find.text('İlk dokunduğun kare 5×5 açılacak'), findsNothing);
    expect(
      tester.widget<MineBoard>(find.byType(MineBoard)).controller.isFirstClick,
      isFalse,
    );
    expect(progress.stockOf(PreGamePerk.wideOpening), 0);
    expect(progress.gold, 0);
  });
}
