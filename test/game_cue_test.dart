import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/mineclash.dart';
import 'package:mineclash/ui/game_cue.dart';
import 'package:mineclash/ui/game_screen.dart';

void main() {
  late _RecordingCue cue;

  setUp(() {
    cue = _RecordingCue();
    GameCue.shared = cue;
  });

  tearDown(() {
    GameCue.shared = SoftGameCue();
  });

  testWidgets('kare açma bir kez ses ve dokunuş ister', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          controller: _ready(rows: 3, cols: 3, mines: {(0, 0)}),
        ),
      ),
    );
    await tester.pump();
    cue.events.clear();

    await tester.tap(find.byKey(const ValueKey('cell-0-1')));
    await tester.pump();

    expect(cue.events, ['reveal']);
  });

  testWidgets('bayrak koyma bir kez ses ve dokunuş ister', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          controller: _ready(rows: 3, cols: 3, mines: {(1, 1)}),
        ),
      ),
    );
    await tester.pump();
    cue.events.clear();

    await tester.tap(find.byKey(const ValueKey('cell-action-flag')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();

    expect(cue.events, ['flag']);
  });

  testWidgets('bölüm açılışı ve temizleme geçiş sesi ister', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          controller: _ready(rows: 3, cols: 3, mines: {(0, 0)}),
          onCleared: (_, __, {clearTime = Duration.zero}) {},
        ),
      ),
    );
    await tester.pump();
    expect(cue.events, ['open']);

    await tester.tap(find.byKey(const ValueKey('cell-2-2')));
    await tester.pump();

    expect(cue.events, ['open', 'clear']);
  });
}

class _RecordingCue implements GameCue {
  final events = <String>[];

  @override
  void cellRevealed() => events.add('reveal');

  @override
  void flagPlaced() => events.add('flag');

  @override
  void levelOpened() => events.add('open');

  @override
  void levelCleared() => events.add('clear');
}

BoardController _ready({
  required int rows,
  required int cols,
  required Set<(int, int)> mines,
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
