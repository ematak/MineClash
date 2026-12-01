import 'dart:ui';

/// Tahta hareketinin zamanları. Dalga gecikmesi PRD'deki 15 ms'dir.
abstract final class BoardMotion {
  static const cellSize = 44.0;
  static const cellGap = 3.0;
  static const cellRadius = 8.0;
  static const boardPadding = 12.0;

  static const revealStagger = Duration(milliseconds: 15);
  /// Kısa tut: uzun Opacity/Transform animasyonu kasıyor.
  static const revealDuration = Duration(milliseconds: 90);
  static const revealStartScale = 0.92;

  static const mineStagger = Duration(milliseconds: 30);
  static const shake = Duration(milliseconds: 200);

  static const pressScale = 0.94;
  static const satisfiedOpacity = 0.45;

  static const minZoom = 0.2;
  static const maxZoom = 3.0;

  static Offset cellOrigin(int row, int col) {
    return Offset(
      boardPadding + col * (cellSize + cellGap),
      boardPadding + row * (cellSize + cellGap),
    );
  }

  static Size boardSize(int rows, int cols) {
    return Size(
      cols * cellSize + (cols - 1) * cellGap + boardPadding * 2,
      rows * cellSize + (rows - 1) * cellGap + boardPadding * 2,
    );
  }
}
