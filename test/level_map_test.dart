import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/layers/fog_layer.dart';
import 'package:mineclash/ui/layers/time_attack_layer.dart';
import 'package:mineclash/ui/level_badge.dart';
import 'package:mineclash/ui/level_map_screen.dart';
import 'package:mineclash/ui/game_screen.dart';

void main() {
  Future<void> pumpMap(WidgetTester tester, CampaignProgress progress) async {
    await tester.pumpWidget(
      MaterialApp(home: LevelMapScreen(progress: progress)),
    );
    await tester.pump();
  }

  testWidgets('harita dikey kayar ve her 10. bölüm özel ikon taşır', (
    tester,
  ) async {
    await pumpMap(tester, CampaignProgress());

    final scroll = tester.widget<SingleChildScrollView>(
      find.byKey(const ValueKey('level-map-scroll')),
    );
    expect(scroll.scrollDirection, Axis.vertical);
    expect(find.text('Bölüm haritası'), findsOneWidget);

    expect(_badge(tester, 10), LevelBadge.hourglass);
    expect(_badge(tester, 20), LevelBadge.fog);
    expect(_badge(tester, 30), LevelBadge.skull);
    expect(_badge(tester, 40), LevelBadge.question);
    expect(find.byKey(const ValueKey('badge-5')), findsNothing);
    expect(find.byKey(const ValueKey('badge-15')), findsNothing);
    expect(find.byKey(const ValueKey('badge-4')), findsNothing);

    expect(
      tester
          .widget<LevelNode>(find.byKey(const ValueKey('level-node-1')))
          .unlocked,
      isTrue,
    );
    expect(
      tester
          .widget<LevelNode>(find.byKey(const ValueKey('level-node-2')))
          .unlocked,
      isFalse,
    );
  });

  testWidgets('kilitli bölüm açılmaz, açık bölüm oyuna gider', (tester) async {
    await pumpMap(tester, CampaignProgress());

    await tester.tap(find.byKey(const ValueKey('level-node-2')));
    await tester.pump();
    expect(find.byType(GameScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('level-node-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Bölüm 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Harita'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bölüm haritası'), findsOneWidget);
  });

  testWidgets('kazanılan yıldız sonraki bölümü açar', (tester) async {
    final progress = CampaignProgress();
    await pumpMap(tester, progress);

    progress.recordWin(1, 2);
    await tester.pump();

    final first = tester.widget<LevelNode>(
      find.byKey(const ValueKey('level-node-1')),
    );
    final second = tester.widget<LevelNode>(
      find.byKey(const ValueKey('level-node-2')),
    );
    expect(first.stars, 2);
    expect(second.unlocked, isTrue);
    expect(second.current, isTrue);
  });

  testWidgets('süre ve sis katmanları boss bölümünde görünür', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 10)),
    );
    await tester.pump();

    expect(find.byType(TimeAttackLayer), findsOneWidget);
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('10 kare sonra +3 sn'), findsOneWidget);
    expect(find.byType(FogLayer), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 20)),
    );
    await tester.pump();

    expect(find.byType(FogLayer), findsOneWidget);
    expect(find.text('Sisli vadi · görüş 5×5'), findsOneWidget);
    expect(find.byType(TimeAttackLayer), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(levelNumber: 50)),
    );
    await tester.pump();

    expect(find.byType(TimeAttackLayer), findsOneWidget);
    expect(find.byType(FogLayer), findsOneWidget);
  });
}

LevelBadge _badge(WidgetTester tester, int level) {
  return tester
      .widget<LevelBadgeIcon>(find.byKey(ValueKey('badge-$level')))
      .badge;
}
