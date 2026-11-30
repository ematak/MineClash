import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/board_motion.dart';
import 'package:mineclash/ui/cell_tile.dart';
import 'package:mineclash/ui/game_screen.dart';

void main() {
  Future<void> pumpGame(WidgetTester tester,
      {BoardController? controller}) async {
    await tester.pumpWidget(
      MaterialApp(home: GameScreen(controller: controller)),
    );
    await tester.pump();
  }

  testWidgets('oyun ekranı kaydırma ve yakınlaştırmayı kapalı tutar', (
    tester,
  ) async {
    await pumpGame(tester);

    final viewer =
        tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
    expect(viewer.scaleEnabled, isFalse);
    expect(viewer.panEnabled, isFalse);
    expect(viewer.minScale, BoardMotion.minZoom);
    expect(viewer.maxScale, BoardMotion.maxZoom);
    expect(find.text('Kadıköy'), findsOneWidget);
    expect(find.byType(CellTile), findsNWidgets(49));
  });

  testWidgets('açılış dalgası her halkada 15 ms gecikir', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(
        rows: 5,
        cols: 5,
        mines: {(0, 0)},
      ),
    );

    await tester.tap(find.byKey(const ValueKey('cell-4-4')));
    await tester.pump(const Duration(milliseconds: 29));

    expect(find.byKey(const ValueKey('face-4-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('face-4-2')), findsNothing);

    await tester.pump(const Duration(milliseconds: 2));
    expect(find.byKey(const ValueKey('face-4-2')), findsOneWidget);
  });

  testWidgets('aç modunda kısa dokunuş bayrak koymaz', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    await tester.tap(find.byKey(const ValueKey('cell-2-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.byKey(const ValueKey('flag-2-2')), findsNothing);
    expect(find.byKey(const ValueKey('face-2-2')), findsOneWidget);
  });

  testWidgets('seçilen karenin bayrağı kareyi açmaz', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    await tester.tap(find.byKey(const ValueKey('cell-action-flag')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();

    expect(find.byKey(const ValueKey('flag-1-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('face-1-1')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();
    expect(find.byKey(const ValueKey('flag-1-1')), findsNothing);
    expect(find.byKey(const ValueKey('face-1-1')), findsNothing);
  });

  testWidgets('yalnız doğru bayraklanan sayı 0.45 opaklığına soluklaşır', (
    tester,
  ) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump(const Duration(milliseconds: 200));

    AnimatedOpacity digit() {
      return tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('digit-0-0')),
      );
    }

    expect(digit().opacity, 1);

    await tester.tap(find.byKey(const ValueKey('cell-action-flag')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cell-0-1')));
    await tester.pump();
    expect(digit().opacity, 1);

    await tester.tap(find.byKey(const ValueKey('cell-0-1')));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();

    expect(digit().opacity, BoardMotion.satisfiedOpacity);
  });

  testWidgets('açılmış sayıya dokununca komşular her iki modda açılır', (
    tester,
  ) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('cell-action-flag')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey('face-0-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('face-1-0')), findsOneWidget);
  });

  testWidgets('mayınlı komşular basılı durur, açılmaz', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump(const Duration(milliseconds: 200));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('cell-0-0'))),
    );
    await tester.pump();

    expect(
      tester.widget<CellTile>(find.byKey(const ValueKey('cell-0-1'))).pressed,
      isTrue,
    );
    expect(
      tester.widget<CellTile>(find.byKey(const ValueKey('cell-1-0'))).pressed,
      isTrue,
    );

    await gesture.up();
    await tester.pump();

    expect(find.byKey(const ValueKey('face-0-1')), findsNothing);
    expect(
      tester.widget<CellTile>(find.byKey(const ValueKey('cell-0-1'))).pressed,
      isFalse,
    );
  });

  testWidgets('kazma modunda 140-249 ms arası kare açılmaz', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('cell-2-2'))),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pump();

    expect(find.byKey(const ValueKey('face-2-2')), findsNothing);
    expect(find.byKey(const ValueKey('flag-2-2')), findsNothing);
  });

  testWidgets('kazma modunda 250 ms basış bayrak koyar', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('cell-2-2'))),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pump();

    expect(find.byKey(const ValueKey('flag-2-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('face-2-2')), findsNothing);
  });

  testWidgets('sis, son tıklamanın 5×5 dışını örter', (tester) async {
    await pumpGame(
      tester,
      controller: _ready(
        rows: 9,
        cols: 9,
        mines: {(0, 0)},
        boss: BossMechanic.fogOfWar,
        levelNumber: 10,
      ),
    );

    expect(find.byType(FogVeil), findsNothing);
    await tester.tap(find.byKey(const ValueKey('cell-8-8')));
    await tester.pump();

    expect(find.byKey(const ValueKey('fog-8-8')), findsNothing);
    expect(find.byKey(const ValueKey('fog-8-5')), findsOneWidget);
  });

  testWidgets('şehir rengi tahta kenarlığına vurur', (tester) async {
    Future<Color> frameColor(int level) async {
      await tester.pumpWidget(
        MaterialApp(home: GameScreen(levelNumber: level)),
      );
      await tester.pump();
      final frame = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('board-frame')),
      );
      final border = (frame.decoration as BoxDecoration).border! as Border;
      return border.top.color;
    }

    expect(await frameColor(1), const Color(0xFF1E6F8C));
    expect(await frameColor(12), const Color(0xFFC4653A));
    expect(await frameColor(25), isNot(const Color(0xFFC4653A)));
  });

  testWidgets('telefon genişliğinde sonuç kartı taşmaz', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpGame(
      tester,
      controller: _ready(rows: 3, cols: 3, mines: {(0, 0)}),
    );
    await tester.tap(find.byKey(const ValueKey('cell-2-2')));
    await tester.pump();

    expect(find.text('Temizlendi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

BoardController _ready({
  required int rows,
  required int cols,
  required Set<(int, int)> mines,
  BossMechanic boss = BossMechanic.none,
  int levelNumber = 1,
}) {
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
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      mineCount: mines.length,
      bossMechanic: boss,
      targetTimeSeconds: 90,
    ),
    board: board,
    minesReady: true,
    seed: 1,
  );
}
