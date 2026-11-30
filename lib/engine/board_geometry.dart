import '../models/cell_model.dart';

/// Komşuluk ve mayın sayımı. Delik kareler komşu değildir.
abstract final class BoardGeometry {
  static const List<(int, int)> deltas = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  static List<CellModel> playableNeighbors(
    List<List<CellModel>> board,
    int row,
    int col,
  ) {
    final rows = board.length;
    final cols = board.first.length;
    final neighbors = <CellModel>[];
    for (final (dr, dc) in deltas) {
      final nextRow = row + dr;
      final nextCol = col + dc;
      if (nextRow < 0 || nextCol < 0 || nextRow >= rows || nextCol >= cols) {
        continue;
      }
      final cell = board[nextRow][nextCol];
      if (!cell.isPlayable) continue;
      neighbors.add(cell);
    }
    return neighbors;
  }

  static void recalculateAdjacency(List<List<CellModel>> board) {
    for (final row in board) {
      for (final cell in row) {
        if (!cell.isPlayable) {
          cell.adjacentMines = 0;
          continue;
        }
        var mines = 0;
        for (final neighbor in playableNeighbors(board, cell.row, cell.col)) {
          if (neighbor.isMine) mines++;
        }
        cell.adjacentMines = mines;
      }
    }
  }
}
