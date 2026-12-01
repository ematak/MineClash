import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/duel/duel_match.dart';
import 'package:mineclash/duel/memory_duel_backend.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/campaign_progress.dart';
import 'package:mineclash/ui/duel_lobby_screen.dart';
import 'package:mineclash/ui/duel_screen.dart';
import 'package:mineclash/ui/level_map_screen.dart';

void main() {
  testWidgets('hemen oyna iki oyuncuyu aynı odaya bağlar', (tester) async {
    final hub = MemoryDuelHub();
    await tester.pumpWidget(
      MaterialApp(
        home: DuelLobbyScreen(backend: MemoryDuelBackend(hub: hub)),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('duel-quick')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Rakip bekleniyor'), findsOneWidget);

    final guest = await DuelMatch.quick(MemoryDuelBackend(hub: hub));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(guest.isLive, isTrue);
    expect(find.byType(DuelScreen), findsOneWidget);
  });

  testWidgets('haritadan oda kurulur ve kod görünür', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LevelMapScreen(
          progress: CampaignProgress(),
          duels: MemoryDuelBackend(),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('duel-entry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(DuelLobbyScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('duel-host')));
    await tester.pump();
    await tester.pump();

    final code = tester.widget<Text>(find.byKey(const ValueKey('duel-code')));
    expect(code.data, hasLength(5));
    expect(find.text('Rakip bekleniyor'), findsOneWidget);
    expect(find.textContaining('Mayına basan kaybeder'), findsOneWidget);
  });

  testWidgets('rakibin açtığı kare aynı tahtada görünür ve mayın kaybettirir',
      (tester) async {
    final hub = MemoryDuelHub();
    final host = await DuelMatch.host(MemoryDuelBackend(hub: hub));
    final guest = await DuelMatch.join(
      MemoryDuelBackend(hub: hub),
      host.setup.code,
    );
    await tester.pump();

    await tester.pumpWidget(MaterialApp(home: DuelScreen(match: host)));
    await tester.pump();

    expect(find.text('Düello'), findsOneWidget);
    expect(find.text('Sıra sende'), findsOneWidget);
    expect(find.text('Sen 0'), findsOneWidget);
    expect(find.text('Rakip 0'), findsOneWidget);

    final probe = BoardController(
      config: guest.setup.config,
      seed: guest.setup.seed,
    );
    probe.shareLayout(
      safeRow: guest.setup.safeRow,
      safeCol: guest.setup.safeCol,
    );
    guest.sendAction('reveal', guest.setup.safeRow, guest.setup.safeCol);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      find.byKey(
        ValueKey('face-${guest.setup.safeRow}-${guest.setup.safeCol}'),
      ),
      findsNothing,
    );

    host.sendAction('reveal', host.setup.safeRow, host.setup.safeCol);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(
      find.byKey(
        ValueKey('face-${guest.setup.safeRow}-${guest.setup.safeCol}'),
      ),
      findsOneWidget,
    );
    expect(find.text('Sıra rakipte'), findsOneWidget);
    expect(find.byKey(const ValueKey('duel-quip')), findsOneWidget);
    expect(find.text('Sen 0'), findsNothing);
    expect(find.textContaining('Kazandın'), findsNothing);

    final mine = probe.cells.firstWhere((cell) => cell.isMine);
    guest.sendAction('reveal', mine.row, mine.col);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.textContaining('Kazandın'), findsOneWidget);
    expect(
        find.byKey(ValueKey('face-${mine.row}-${mine.col}')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await host.close();
    await guest.close();
  });

  testWidgets('rövanş ve rakip mesajı bildirimle açılır', (tester) async {
    final hub = MemoryDuelHub();
    final host = await DuelMatch.host(MemoryDuelBackend(hub: hub));
    final guest = await DuelMatch.join(
      MemoryDuelBackend(hub: hub),
      host.setup.code,
    );
    await tester.pumpWidget(MaterialApp(home: DuelScreen(match: host)));
    await tester.pump();

    guest.sendChat('selam');
    await tester.pump();

    expect(find.text('Rakip mesaj gönderdi'), findsOneWidget);
    expect(find.byKey(const ValueKey('duel-chat-log')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('duel-chat-notice')));
    await tester.pump();
    expect(find.text('Rakip: selam'), findsOneWidget);

    final probe = BoardController(
      config: host.setup.config,
      seed: host.setup.seed,
    );
    probe.shareLayout(
      safeRow: host.setup.safeRow,
      safeCol: host.setup.safeCol,
    );
    final mine = probe.cells.firstWhere((cell) => cell.isMine);
    host.sendAction('reveal', host.setup.safeRow, host.setup.safeCol);
    await tester.pump();
    guest.sendAction('reveal', mine.row, mine.col);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.byKey(const ValueKey('duel-rematch')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('duel-rematch')));
    await tester.pump();
    expect(find.text('Rövanş istedin'), findsOneWidget);

    guest.voteRematch();
    await tester.pump();
    expect(find.text('Sıra sende'), findsOneWidget);
    expect(find.textContaining('Kazandın'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await host.close();
    await guest.close();
  });
}
