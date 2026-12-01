import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/duel/memory_duel_backend.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/duel_lobby_screen.dart';
import 'package:mineclash/ui/game_screen.dart';
import 'package:mineclash/ui/home_screen.dart';
import 'package:mineclash/ui/campaign_map_screen.dart';
import 'package:mineclash/ui/shop_screen.dart';

void main() {
  test('anıt gölgelendiricisi derlenir', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final program = await ui.FragmentProgram.fromAsset('shaders/monument.frag');
    program.fragmentShader().dispose();
  });

  Future<void> pumpHome(
    WidgetTester tester,
    CampaignProgress progress, {
    MemoryDuelBackend? duels,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          progress: progress,
          duels: duels,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('açılış kadıköy kartını ve yıldızları gösterir', (tester) async {
    await pumpHome(tester, CampaignProgress());

    expect(find.byKey(const ValueKey('home-profile')), findsOneWidget);
    expect(find.text('İSTANBUL'), findsOneWidget);
    expect(find.text('Kadıköy'), findsOneWidget);
    expect(find.text('BÖLÜM 1'), findsOneWidget);
    expect(find.text('OYNA'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-stars'))).data,
      '0',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-gold'))).data,
      '0',
    );
    expect(find.text('Mağaza'), findsOneWidget);
    expect(find.text('Online 1v1'), findsOneWidget);
    expect(find.text('Ana sayfa'), findsOneWidget);
    expect(find.text('Bölümler'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-daily')), findsOneWidget);
    expect(find.textContaining('Günlük'), findsOneWidget);
  });

  testWidgets('günlük kapısından hub açılır', (tester) async {
    await pumpHome(tester, CampaignProgress());

    await tester.tap(find.byKey(const ValueKey('home-daily')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Günlük giriş hediyesi'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-hub-play')), findsOneWidget);
  });

  testWidgets('kazanılan yıldızdan sonra moda kartı açılır', (tester) async {
    final progress = CampaignProgress();
    await progress.recordWin(1, 2);
    await pumpHome(tester, progress);

    expect(find.text('Moda'), findsOneWidget);
    expect(find.text('BÖLÜM 2'), findsOneWidget);
    expect(find.text('OYNA'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('home-stars'))).data,
        '2');
  });

  testWidgets('oyna, harita, düello ve ayarlar kapıları açılır',
      (tester) async {
    await pumpHome(tester, CampaignProgress(), duels: MemoryDuelBackend());

    await tester.tap(find.byKey(const ValueKey('home-play')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameScreen), findsOneWidget);

    Navigator.of(tester.element(find.byType(GameScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const ValueKey('home-shop')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(find.text('Stokta yok · 75\$'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-stage')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(ShopScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-duel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(DuelLobbyScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('home-settings')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Ses'), findsOneWidget);
    expect(find.text('Titreşim'), findsOneWidget);
    expect(find.byType(DuelLobbyScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.byKey(const ValueKey('home-chapters')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(CampaignMapScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('home-stage')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-stage')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
  });
}
