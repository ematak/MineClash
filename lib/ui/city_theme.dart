import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

/// Bölümün şehrinden tahta vurgu rengi. Katalog dışı bölümlerde yoktur.
Color? cityThemeColor(int levelNumber) {
  for (final region in const SampleCityRepository().loadRegions()) {
    for (final node in region.levels) {
      if (node.levelNumber == levelNumber) return _hex(region.themeColorHex);
    }
  }
  return null;
}

Color _hex(String hex) {
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

/// Şehir rengini alt ağaçtaki [BoardPalette] okumalarına taşır.
class CityBoardTheme extends StatelessWidget {
  const CityBoardTheme({
    super.key,
    required this.levelNumber,
    required this.child,
  });

  final int levelNumber;
  final Widget child;

  static Color? accentOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_CityAccent>()?.color;
  }

  @override
  Widget build(BuildContext context) {
    final color = cityThemeColor(levelNumber);
    if (color == null) return child;
    return _CityAccent(color: color, child: child);
  }
}

class _CityAccent extends InheritedWidget {
  const _CityAccent({required this.color, required super.child});

  final Color color;

  @override
  bool updateShouldNotify(_CityAccent oldWidget) => oldWidget.color != color;
}
