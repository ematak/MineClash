import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mineclash/duel/duel_backend.dart';
import 'package:mineclash/mineclash.dart' hide LevelNode;

import 'campaign_map_screen.dart';
import 'campaign_progress.dart';
import 'duel_lobby_screen.dart';
import 'game_screen.dart';
import 'home_monument.dart';
import 'play_settings.dart';
import 'shop_screen.dart';

/// Açılış sahnesi. Sahne görseli yerinde kalır; menü anında değişir.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.progress,
    this.onToggleTheme,
    this.duels,
    this.cities = const SampleCityRepository(),
  });

  final CampaignProgress progress;
  final VoidCallback? onToggleTheme;
  final DuelBackend? duels;
  final CityRegionRepository cities;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _Section { shop, duel, map, settings }

class _HomeScreenState extends State<HomeScreen> {
  final ValueNotifier<_Section?> _section = ValueNotifier(null);
  late final Widget _shopPage = ShopScreen(
    progress: widget.progress,
    embedded: true,
  );
  late final Widget _mapPage = CampaignMapScreen(
    progress: widget.progress,
    onToggleTheme: widget.onToggleTheme,
    embedded: true,
  );
  late final Widget _settingsPage = const _SettingsDesk();
  Widget? _duelPage;

  @override
  void initState() {
    super.initState();
    final duels = widget.duels;
    if (duels != null) {
      _duelPage = DuelLobbyScreen(backend: duels, embedded: true);
    }
  }

  @override
  void dispose() {
    _section.dispose();
    super.dispose();
  }

  int get _level {
    final next = widget.progress.unlockedLevel;
    if (next >= 1 && next <= widget.progress.levelCount) return next;
    return widget.progress.levelCount;
  }

  int get _stars {
    var total = 0;
    for (var level = 1; level <= widget.progress.levelCount; level++) {
      total += widget.progress.starsFor(level);
    }
    return total;
  }

  _Resume get _resume {
    final level = _level;
    for (final region in widget.cities.loadRegions()) {
      for (final node in region.levels) {
        if (node.levelNumber == level) {
          return _Resume(
            level: level,
            city: region.cityName,
            district: node.districtName,
            hint: node.landmarkHint,
            accent: _color(region.themeColorHex),
          );
        }
      }
    }
    return _Resume(level: level);
  }

  void _playCampaign() {
    final spot = _resume;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          levelNumber: spot.level,
          title: spot.district,
          caption: spot.city == null ? null : '${spot.city} · ${spot.hint}',
          onToggleTheme: widget.onToggleTheme,
          onCleared: widget.progress.recordWin,
          progress: widget.progress,
        ),
      ),
    );
  }

  void _select(_Section section) {
    _section.value = _section.value == section ? null : section;
  }

  void _home() {
    if (_section.value == null) return;
    _section.value = null;
  }

  Widget _kept(_Section? current, _Section page, Widget child) {
    final visible = current == page;
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: MediaQuery.paddingOf(context).copyWith(
              bottom: MediaQuery.paddingOf(context).bottom + 110,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF7EC8F8),
      body: Stack(
        fit: StackFit.expand,
        children: [
          ListenableBuilder(
            listenable: widget.progress,
            builder: (context, _) {
              return RepaintBoundary(
                child: HomeMonument(label: _LevelTitle(spot: _resume)),
              );
            },
          ),
          ValueListenableBuilder<_Section?>(
            valueListenable: _section,
            builder: (context, section, _) {
              final ground = switch (section) {
                null => null,
                _Section.shop || _Section.duel => const Color(0xFF070B10),
                _Section.map => const Color(0xFF0E141B),
                _Section.settings => const Color(0xFFE8F6FC),
              };
              if (ground == null) return const SizedBox.shrink();
              return ColoredBox(color: ground);
            },
          ),
          ValueListenableBuilder<_Section?>(
            valueListenable: _section,
            builder: (context, section, _) {
              return ListenableBuilder(
                listenable: widget.progress,
                builder: (context, _) {
                  final spot = _resume;
                  return SafeArea(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Offstage(
                          offstage: section != null,
                          child: Column(
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 6, 14, 0),
                                child: _Hud(
                                  level: spot.level,
                                  stars: _stars,
                                  gold: widget.progress.gold,
                                  onShop: () => _select(_Section.shop),
                                ),
                              ),
                              const Expanded(child: SizedBox.shrink()),
                              _PlayButton(spot: spot, onPlay: _playCampaign),
                              const SizedBox(height: 132),
                            ],
                          ),
                        ),
                        _kept(section, _Section.shop, _shopPage),
                        if (_duelPage != null)
                          _kept(section, _Section.duel, _duelPage!),
                        _kept(section, _Section.map, _mapPage),
                        _kept(section, _Section.settings, _settingsPage),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: _BottomBar(
                            duelEnabled: widget.duels != null,
                            selected: section,
                            onShop: () => _select(_Section.shop),
                            onDuel: () => _select(_Section.duel),
                            onHome: _home,
                            onChapters: () => _select(_Section.map),
                            onSettings: () => _select(_Section.settings),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Resume {
  const _Resume({
    required this.level,
    this.city,
    this.district,
    this.hint,
    this.accent = const Color(0xFF1E6F8C),
  });

  final int level;
  final String? city;
  final String? district;
  final String? hint;
  final Color accent;
}

class _Hud extends StatelessWidget {
  const _Hud({
    required this.level,
    required this.stars,
    required this.gold,
    required this.onShop,
  });

  final int level;
  final int stars;
  final int gold;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _GlossPill(
          fill: const [Color(0xF2FFFFFF), Color(0xD9E7F4FB)],
          border: const Color(0x66FFFFFF),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_rounded,
                  color: Color(0xFF1B4660), size: 18),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kaşif',
                    style: TextStyle(
                      color: Color(0xFF16324A),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    'Seviye $level',
                    style: const TextStyle(
                      color: Color(0xFF4E6B7C),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        _GlossPill(
          key: const ValueKey('home-gold-chip'),
          onTap: onShop,
          fill: const [Color(0xFFFFD56A), Color(0xFFE0961A), Color(0xFFB86A08)],
          border: const Color(0xFF8A4E08),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on_rounded,
                  color: Color(0xFFFFF6D4), size: 18),
              const SizedBox(width: 4),
              Text(
                '$gold',
                key: const ValueKey('home-gold'),
                style: const TextStyle(
                  color: Color(0xFFFFF8E8),
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _GlossPill(
          fill: const [Color(0xFFFFD56A), Color(0xFFE0961A)],
          border: const Color(0xFF8A4E08),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded,
                  color: Color(0xFFFFF6D4), size: 18),
              const SizedBox(width: 2),
              Text(
                '$stars',
                key: const ValueKey('home-stars'),
                style: const TextStyle(
                  color: Color(0xFFFFF8E8),
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlossPill extends StatelessWidget {
  const _GlossPill({
    super.key,
    required this.fill,
    required this.border,
    required this.child,
    this.onTap,
  });

  final List<Color> fill;
  final Color border;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: fill,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _LevelTitle extends StatelessWidget {
  const _LevelTitle({required this.spot});

  final _Resume spot;

  @override
  Widget build(BuildContext context) {
    final city = spot.city ?? 'MineClash';
    final district = spot.district ?? 'Bölüm ${spot.level}';
    return SizedBox(
      width: 156,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8C5A2B), Color(0xFF5C3818)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF3E2410),
              offset: Offset(0, 5),
            ),
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 8,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF8E8), Color(0xFFF0D7A4)],
              ),
              border: Border.all(color: const Color(0xFFC9A15A), width: 1.4),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    city,
                    key: const ValueKey('home-city'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: spot.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    district,
                    key: const ValueKey('home-district'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF2A2118),
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatefulWidget {
  const _PlayButton({required this.spot, required this.onPlay});

  final _Resume spot;
  final VoidCallback onPlay;

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton> {
  static const _lip = 8.0;
  var _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final sunk = _pressed ? _lip : 0.0;
    return Center(
      child: GestureDetector(
        key: const ValueKey('home-play'),
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) {
          _setPressed(false);
          widget.onPlay();
        },
        child: SizedBox(
          width: 244,
          height: 70,
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                top: _lip,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF8C1418),
                    borderRadius: BorderRadius.all(Radius.circular(22)),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 60),
                curve: Curves.easeOut,
                left: 0,
                right: 0,
                top: sunk,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFFF8A72),
                        Color(0xFFEF3B34),
                        Color(0xFFC81E24),
                      ],
                      stops: [0, 0.46, 1],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFFD7CC),
                      width: 1.5,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned(
                        left: 16,
                        right: 16,
                        top: 5,
                        height: 14,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)],
                            ),
                          ),
                        ),
                      ),
                      Text(
                        'OYNA · Bölüm ${widget.spot.level}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'serif',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          height: 1,
                          shadows: [
                            Shadow(
                              color: Color(0x66000000),
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatefulWidget {
  const _BottomBar({
    required this.duelEnabled,
    required this.selected,
    required this.onShop,
    required this.onDuel,
    required this.onHome,
    required this.onChapters,
    required this.onSettings,
  });

  final bool duelEnabled;
  final _Section? selected;
  final VoidCallback onShop;
  final VoidCallback onDuel;
  final VoidCallback onHome;
  final VoidCallback onChapters;
  final VoidCallback onSettings;

  int get slot {
    return switch (selected) {
      _Section.shop => 0,
      _Section.duel => 1,
      _Section.map => 3,
      _Section.settings => 4,
      _ => 2,
    };
  }

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  double _from = 2;
  double _to = 2;

  @override
  void initState() {
    super.initState();
    _from = widget.slot.toDouble();
    _to = _from;
    _motion.value = 1;
  }

  @override
  void didUpdateWidget(covariant _BottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.slot.toDouble();
    if (next == _to) return;
    _from = _pos;
    _to = next;
    _motion.forward(from: 0);
  }

  double get _pos {
    final t = Curves.easeOutCubic.transform(_motion.value.clamp(0.0, 1.0));
    return _from + (_to - _from) * t;
  }

  List<
      ({
        int slot,
        String key,
        String label,
        _BarIcon icon,
        bool enabled,
        VoidCallback onTap
      })> get _items => [
        (
          slot: 0,
          key: 'home-shop',
          label: 'Mağaza',
          icon: _BarIcon.shop,
          enabled: true,
          onTap: widget.onShop,
        ),
        (
          slot: 1,
          key: 'home-duel',
          label: 'Online 1v1',
          icon: _BarIcon.duel,
          enabled: widget.duelEnabled,
          onTap: widget.onDuel,
        ),
        (
          slot: 2,
          key: 'home-stage',
          label: 'Ana sayfa',
          icon: _BarIcon.home,
          enabled: true,
          onTap: widget.onHome,
        ),
        (
          slot: 3,
          key: 'home-chapters',
          label: 'Bölümler',
          icon: _BarIcon.chapters,
          enabled: true,
          onTap: widget.onChapters,
        ),
        (
          slot: 4,
          key: 'home-settings',
          label: 'Ayarlar',
          icon: _BarIcon.gear,
          enabled: true,
          onTap: widget.onSettings,
        ),
      ];

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _motion,
      builder: (context, _) {
        final pos = _pos;
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
          child: CustomPaint(
            painter: _DockPainter(pos),
            child: SizedBox(
              height: 100,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in _items)
                      Expanded(
                        child: _MenuPlate(
                          key: ValueKey(item.key),
                          lift: _lift(pos, item.slot),
                          label: item.label,
                          icon: item.icon,
                          onTap: item.enabled ? item.onTap : null,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _lift(double pos, int index) {
    return (1 - (pos - index).abs()).clamp(0.0, 1.0);
  }
}

class _DockPainter extends CustomPainter {
  const _DockPainter(this.pos);

  final double pos;

  @override
  void paint(Canvas canvas, Size size) {
    final face = _shape(size);
    canvas.drawPath(
      face.shift(const Offset(0, 4)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawPath(face, Paint()..color = const Color(0xF7FBF8F3));
    canvas.save();
    canvas.clipPath(face);
    final mid = size.width / 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(mid, 32),
        width: size.width / 5 * 0.92,
        height: 12,
      ),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.restore();
    canvas.drawPath(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFFFFFFF),
    );
    const inset = 8.0;
    final cell = (size.width - inset * 2) / 5;
    final cx = inset + cell * pos + cell / 2;
    canvas.drawCircle(
      Offset(cx, size.height - 12),
      2.5,
      Paint()..color = const Color(0xFF6B3A16),
    );
  }

  Path _shape(Size size) {
    const corner = 32.0;
    const rise = 13.0;
    final top = 36.0;
    final bottom = size.height - 4;
    final left = 0.0;
    final right = size.width;
    final center = right / 2;
    final span = center;
    final curve = (span * span + rise * rise) / (2 * rise);
    final archY = top - rise + curve;
    final filletY = archY -
        math.sqrt(
          math.max(
            0.0,
            (curve - corner) * (curve - corner) -
                (corner - center) * (corner - center),
          ),
        );
    final leftFillet = Offset(left + corner, filletY);
    final rightFillet = Offset(right - corner, filletY);

    Offset onArch(Offset fillet) {
      final vx = fillet.dx - center;
      final vy = fillet.dy - archY;
      final len = math.sqrt(vx * vx + vy * vy);
      return Offset(center + vx / len * curve, archY + vy / len * curve);
    }

    final leftJoin = onArch(leftFillet);
    final rightJoin = onArch(rightFillet);

    double yAt(double x) {
      final d = x - center;
      return archY - math.sqrt(math.max(0.0, curve * curve - d * d));
    }

    double angle(Offset origin, Offset point) {
      return math.atan2(point.dy - origin.dy, point.dx - origin.dx);
    }

    double sweep(double from, double to) {
      var turn = to - from;
      if (turn < 0) turn += math.pi * 2;
      return turn;
    }

    final path = Path()..moveTo(left, filletY);
    path.arcTo(
      Rect.fromCircle(center: leftFillet, radius: corner),
      angle(leftFillet, Offset(left, filletY)),
      sweep(angle(leftFillet, Offset(left, filletY)),
          angle(leftFillet, leftJoin)),
      false,
    );
    const steps = 40;
    for (var i = 1; i <= steps; i++) {
      final x = leftJoin.dx + (rightJoin.dx - leftJoin.dx) * i / steps;
      path.lineTo(x, yAt(x));
    }
    path.arcTo(
      Rect.fromCircle(center: rightFillet, radius: corner),
      angle(rightFillet, rightJoin),
      sweep(angle(rightFillet, rightJoin),
          angle(rightFillet, Offset(right, filletY))),
      false,
    );
    path
      ..lineTo(right, bottom - corner)
      ..arcToPoint(
        Offset(right - corner, bottom),
        radius: const Radius.circular(corner),
      )
      ..lineTo(left + corner, bottom)
      ..arcToPoint(
        Offset(left, bottom - corner),
        radius: const Radius.circular(corner),
      )
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _DockPainter oldDelegate) {
    return oldDelegate.pos != pos;
  }
}

class _MenuPlate extends StatefulWidget {
  const _MenuPlate({
    super.key,
    required this.lift,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final double lift;
  final String label;
  final _BarIcon icon;
  final VoidCallback? onTap;

  @override
  State<_MenuPlate> createState() => _MenuPlateState();
}

class _MenuPlateState extends State<_MenuPlate> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final lift = widget.lift;
    final scale = (1 + 0.1 * lift) * (_pressed ? 0.92 : 1.0);
    return Opacity(
      opacity: widget.onTap == null ? 0.45 : 1,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) {
          _setPressed(false);
          widget.onTap?.call();
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            const Spacer(),
            Transform.translate(
              offset: Offset(0, -10 * lift),
              child: Column(
                children: [
                  Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scale: scale,
                    child: _ChunkIcon(widget.icon, selected: false),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color.lerp(
                        const Color(0xFF5C6B76),
                        const Color(0xFF6B3A16),
                        lift,
                      ),
                      fontFamily: 'serif',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.15,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

enum _BarIcon { shop, duel, home, chapters, gear }

class _ChunkIcon extends StatelessWidget {
  const _ChunkIcon(this.icon, {required this.selected});

  final _BarIcon icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(32),
      painter: _ChunkPainter(icon, selected: selected),
    );
  }
}

class _ChunkPainter extends CustomPainter {
  const _ChunkPainter(this.icon, {required this.selected});

  final _BarIcon icon;
  final bool selected;

  Color get _ink =>
      selected ? const Color(0xFF6B3A16) : const Color(0xFF24303A);

  Color get _deep =>
      selected ? const Color(0xFF4A2810) : const Color(0xFF8A97A1);

  @override
  void paint(Canvas canvas, Size size) {
    switch (icon) {
      case _BarIcon.shop:
        _gift(canvas, size);
      case _BarIcon.duel:
        _duel(canvas, size);
      case _BarIcon.home:
        _home(canvas, size);
      case _BarIcon.chapters:
        _sign(canvas, size);
      case _BarIcon.gear:
        _gear(canvas, size);
    }
  }

  void _gift(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.20, s * 0.42, s * 0.60, s * 0.38),
      Radius.circular(s * 0.14),
    );
    canvas.drawRRect(body.shift(Offset(0, s * 0.04)), Paint()..color = _deep);
    canvas.drawRRect(body, Paint()..color = _ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.16, s * 0.30, s * 0.68, s * 0.16),
        Radius.circular(s * 0.08),
      ),
      Paint()..color = _ink,
    );
    canvas.drawCircle(
        Offset(s * 0.5, s * 0.58), s * 0.055, Paint()..color = _deep);
  }

  void _duel(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(s / 2, s / 2);
    canvas.drawCircle(
        center.translate(0, s * 0.035), s * 0.30, Paint()..color = _deep);
    canvas.drawCircle(center, s * 0.30, Paint()..color = _ink);
    final cut = Paint()
      ..color = const Color(0xFFF4F7F6)
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(s * 0.36, s * 0.36), Offset(s * 0.64, s * 0.64), cut);
    canvas.drawLine(
        Offset(s * 0.64, s * 0.36), Offset(s * 0.36, s * 0.64), cut);
  }

  void _home(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(s / 2, s / 2);
    canvas.drawCircle(
        center.translate(0, s * 0.04), s * 0.36, Paint()..color = _deep);
    canvas.drawCircle(
      center,
      s * 0.34,
      Paint()
        ..color = selected ? const Color(0xFFF6EBD8) : const Color(0xFF12181F),
    );
    canvas.drawCircle(
      center,
      s * 0.34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.06
        ..color = _ink,
    );
    final needle = Paint()
      ..color = _ink
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, center.translate(0, -s * 0.16), needle);
    canvas.drawCircle(center, s * 0.05, Paint()..color = _deep);
  }

  void _sign(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final sheet = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.18, s * 0.18, s * 0.64, s * 0.64),
      Radius.circular(s * 0.16),
    );
    canvas.drawRRect(sheet.shift(Offset(0, s * 0.04)), Paint()..color = _deep);
    canvas.drawRRect(
      sheet,
      Paint()
        ..color = selected ? const Color(0xFFF6EBD8) : const Color(0xFFE7EEF3),
    );
    final ink = Paint()
      ..color = _deep
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round;
    final route = Path()
      ..moveTo(s * 0.34, s * 0.62)
      ..quadraticBezierTo(s * 0.46, s * 0.34, s * 0.66, s * 0.50);
    canvas.drawPath(route, ink);
    canvas.drawCircle(
        Offset(s * 0.34, s * 0.62), s * 0.04, Paint()..color = _deep);
    canvas.drawCircle(
        Offset(s * 0.66, s * 0.50), s * 0.04, Paint()..color = _deep);
  }

  void _gear(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(s / 2, s / 2);
    final tooth = Paint()..color = _ink;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(Offset(0, -s * 0.28), s * 0.09, tooth);
      canvas.rotate(math.pi / 3);
    }
    canvas.restore();
    canvas.drawCircle(center, s * 0.22, Paint()..color = _ink);
    canvas.drawCircle(center, s * 0.09, Paint()..color = _deep);
  }

  @override
  bool shouldRepaint(covariant _ChunkPainter oldDelegate) {
    return oldDelegate.icon != icon || oldDelegate.selected != selected;
  }
}

class _SettingsDesk extends StatelessWidget {
  const _SettingsDesk();

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: ColoredBox(
        color: const Color(0xFFE8F6FC),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 110),
          child: Center(
            child: ListenableBuilder(
              listenable: PlaySettings.instance,
              builder: (context, _) {
                final settings = PlaySettings.instance;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Ayarlar',
                        style: TextStyle(
                          color: Color(0xFF1C3344),
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SettingSwitch(
                        label: 'Ses',
                        value: settings.sound,
                        onChanged: (value) => settings.setSound(value),
                      ),
                      const SizedBox(height: 10),
                      _SettingSwitch(
                        label: 'Titreşim',
                        value: settings.vibration,
                        onChanged: (value) => settings.setVibration(value),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        title: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF1C3344),
            fontWeight: FontWeight.w800,
          ),
        ),
        value: value,
        activeThumbColor: const Color(0xFF1E8A4A),
        onChanged: onChanged,
      ),
    );
  }
}

Color _color(String hex) {
  final value = int.parse(hex.substring(1), radix: 16);
  return Color(0xFF000000 | value);
}
