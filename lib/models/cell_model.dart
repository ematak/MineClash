/// Tahtadaki tek kare.
///
/// [row], [col] ve [isPlayable] yerleşimden sonra değişmez.
/// Oyun durumu alanları [BoardController] tarafından güncellenir.
class CellModel {
  CellModel({
    required this.row,
    required this.col,
    this.isPlayable = true,
    this.isMine = false,
    this.isRevealed = false,
    this.isFlagged = false,
    this.isDefused = false,
    this.isBusted = false,
    this.isNumberHidden = false,
    this.adjacentMines = 0,
  });

  final int row;
  final int col;

  /// `false` ise kare harita deliğidir; tıklanamaz ve komşuluk sayılmaz.
  final bool isPlayable;

  bool isMine;
  bool isRevealed;
  bool isFlagged;

  /// İmha refleksiyle etkisiz bırakılan mayın. Bayrakla durur.
  bool isDefused;

  /// Füzeyle açılmış mayın. Patlamaz, krater olarak durur.
  bool isBusted;

  /// Boss kuralı. Arayüz bu karede rakam yerine `?` gösterir.
  /// Mayın hesabı yine [adjacentMines] üzerinden yürür.
  bool isNumberHidden;

  int adjacentMines;

  bool get isSafe => isPlayable && !isMine;
}
