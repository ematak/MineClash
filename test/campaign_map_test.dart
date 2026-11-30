import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/ui/campaign_map_screen.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/game_screen.dart';

void main() {
  Future<void> pumpMap(WidgetTester tester, CampaignProgress progress) async {
    await tester.pumpWidget(
      MaterialApp(home: CampaignMapScreen(progress: progress)),
    );
    await tester.pump();
  }

  double pixels(WidgetTester tester) {
    return tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .pixels;
  }

  testWidgets('yol ilçeleri gösterir ve aktif düğüm nabız atar', (
    tester,
  ) async {
    await pumpMap(tester, CampaignProgress());

    expect(find.text('1. Kadıköy'), findsOneWidget);
    expect(find.text('5. Galata'), findsOneWidget);
    expect(find.text('15. Uçhisar'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('campaign-city-İstanbul')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('campaign-city-Kapadokya')), findsOneWidget);
    expect(find.byKey(const ValueKey('campaign-pulse')), findsOneWidget);
    expect(find.byKey(const ValueKey('district-art-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('district-art-12')), findsOneWidget);
    expect(find.text('Orta'), findsWidgets);
    expect(find.text('Boss'), findsWidgets);
    expect(pixels(tester), 0);

    final normal =
        tester.getSize(find.byKey(const ValueKey('campaign-disc-1')));
    final boss = tester.getSize(find.byKey(const ValueKey('campaign-disc-10')));
    expect(boss.width, greaterThan(normal.width * 1.2));
  });

  testWidgets('kilitli ilçe açılmaz, açık ilçe oyuna gider', (tester) async {
    await pumpMap(tester, CampaignProgress());

    await tester.tap(find.byKey(const ValueKey('campaign-node-2')));
    await tester.pump();
    expect(find.byType(GameScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('campaign-node-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('açılışta aktif ilçeye kayar ve yıldızları yazar',
      (tester) async {
    final progress = CampaignProgress(
      stars: {
        for (var level = 1; level <= 11; level++) level: level == 1 ? 3 : 1
      },
    );
    await pumpMap(tester, progress);

    expect(find.text('12. Göreme'), findsOneWidget);
    expect(find.text('★★★'), findsOneWidget);
    expect(pixels(tester), greaterThan(600));
    expect(find.byKey(const ValueKey('campaign-pulse')), findsOneWidget);
  });
}
