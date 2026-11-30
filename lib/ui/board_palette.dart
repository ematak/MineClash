import 'package:flutter/material.dart';

import 'city_theme.dart';

/// Açık ve koyu tahta renkleri. Rakamlar pastel ama ayrık durur.
@immutable
class BoardPalette {
  const BoardPalette({
    required this.background,
    required this.surface,
    required this.board,
    required this.covered,
    required this.revealed,
    required this.ink,
    required this.muted,
    required this.ring,
    required this.flag,
    required this.pole,
    required this.mine,
    required this.mineSoft,
    required this.fog,
    required this.star,
    required this.numbers,
  });

  final Color background;
  final Color surface;
  final Color board;
  final Color covered;
  final Color revealed;
  final Color ink;
  final Color muted;
  final Color ring;
  final Color flag;
  final Color pole;
  final Color mine;
  final Color mineSoft;
  final Color fog;
  final Color star;
  final List<Color> numbers;

  static const light = BoardPalette(
    background: Color(0xFFE3F0D8),
    surface: Color(0xFFFFFBF3),
    board: Color(0xFFCDB892),
    covered: Color(0xFF87A86E),
    revealed: Color(0xFFF4E6C8),
    ink: Color(0xFF1C2830),
    muted: Color(0xFF6A7882),
    ring: Color(0xFF2C7A9B),
    flag: Color(0xFFD24E45),
    pole: Color(0xFF2A3842),
    mine: Color(0xFFE15D56),
    mineSoft: Color(0xFFF0C9C4),
    fog: Color(0xD9F4F7F8),
    star: Color(0xFFE2B15A),
    numbers: [
      Color(0xFF1C2830),
      Color(0xFF2F6FDB),
      Color(0xFF1F9D6A),
      Color(0xFFE15A4F),
      Color(0xFF6D5BD0),
      Color(0xFFC47A2C),
      Color(0xFF2A8F9A),
      Color(0xFF243038),
      Color(0xFF7A8791),
    ],
  );

  static const dark = BoardPalette(
    background: Color(0xFF141C16),
    surface: Color(0xFF1C2820),
    board: Color(0xFF243028),
    covered: Color(0xFF3E5644),
    revealed: Color(0xFF2C3830),
    ink: Color(0xFFE7EEF3),
    muted: Color(0xFF93A3AE),
    ring: Color(0xFF7EC8E3),
    flag: Color(0xFFFF7468),
    pole: Color(0xFFE7EEF3),
    mine: Color(0xFFE15D56),
    mineSoft: Color(0xFF6A3A3A),
    fog: Color(0xCC10161C),
    star: Color(0xFFF0C56E),
    numbers: [
      Color(0xFFE7EEF3),
      Color(0xFF6CB2FF),
      Color(0xFF3DDC9A),
      Color(0xFFFF8A7A),
      Color(0xFFB4A6FF),
      Color(0xFFF0B15A),
      Color(0xFF5CDBE2),
      Color(0xFFE7EEF3),
      Color(0xFF9AA8B3),
    ],
  );

  static BoardPalette of(BuildContext context) {
    final darkMode = Theme.of(context).brightness == Brightness.dark;
    final base = darkMode ? dark : light;
    final accent = CityBoardTheme.accentOf(context);
    if (accent == null) return base;
    return base.tinted(accent);
  }

  /// Şehir rengini kenarlık ve vurgu olarak işler.
  BoardPalette tinted(Color accent) {
    return BoardPalette(
      background: background,
      surface: surface,
      board: Color.lerp(board, accent, 0.08)!,
      covered: Color.lerp(covered, accent, 0.1)!,
      revealed: revealed,
      ink: ink,
      muted: muted,
      ring: accent,
      flag: flag,
      pole: pole,
      mine: mine,
      mineSoft: mineSoft,
      fog: fog,
      star: star,
      numbers: numbers,
    );
  }

  Color numberColor(int value) {
    if (value <= 0 || value >= numbers.length) return numbers.first;
    return numbers[value];
  }
}
