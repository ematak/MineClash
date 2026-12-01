import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mineclash/mineclash.dart';

import 'campaign_progress.dart';
import 'district_art.dart';
import 'game_screen.dart';
import 'player_profile.dart';
import 'shop_screen.dart';

/// Saga tarzı bölüm yolu. Aktif ilçe nabız atar ve açılışta ortaya kayar.
class CampaignMapScreen extends StatefulWidget {
  const CampaignMapScreen({
    super.key,
    required this.progress,
    this.onToggleTheme,
    this.cities = const SampleCityRepository(),
    this.embedded = false,
    this.profile,
  });

  final CampaignProgress progress;
  final VoidCallback? onToggleTheme;
  final bool embedded;
  final CityRegionRepository cities;
  final PlayerProfile? profile;

  @override
  State<CampaignMapScreen> createState() => _CampaignMapScreenState();
}

class _CampaignMapScreenState extends State<CampaignMapScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);
  var _anchored = false;
  Color _wash = const Color(0xFF1E6F8C);

  static const _slot = 148.0;
  static const _top = 36.0;
  static const _cityLead = 96.0;
  static const _bottom = 96.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackCity);
    WidgetsBinding.instance.addPostFrameCallback((_) => _anchor());
  }

  @override
  void dispose() {
    _scroll.removeListener(_trackCity);
    _scroll.dispose();
    _pulse.dispose();
    super.dispose();
  }

  List<CityRegion> _regions() {
    if (widget.cities is SampleCityRepository) {
      return (widget.cities as SampleCityRepository).withProgress(
        starsFor: widget.progress.starsFor,
        isUnlocked: widget.progress.isUnlocked,
      );
    }
    return widget.cities.loadRegions();
  }

  int _activeLevel(List<_MapPin> pins) {
    if (pins.isEmpty) return 1;
    final last = pins.last.node.levelNumber;
    final next = widget.progress.unlockedLevel;
    if (next >= 1 && next <= last) return next;
    return last;
  }

  List<_MapPin> _pins(double width, List<CityRegion> regions) {
    final pins = <_MapPin>[];
    var index = 0;
    var y = _top;
    for (final region in regions) {
      for (var local = 0; local < region.levels.length; local++) {
        if (local == 0) y += _cityLead;
        final sway = math.sin(index * 0.85) * (width * 0.22);
        pins.add(
          _MapPin(
            region: region,
            node: region.levels[local],
            opensRegion: local == 0,
            center: Offset(width / 2 + sway, y),
          ),
        );
        y += _slot;
        index++;
      }
    }
    return pins;
  }

  void _anchor() {
    if (!mounted || _anchored || !_scroll.hasClients) return;
    final pins = _pins(
      _scroll.position.viewportDimension == 0
          ? MediaQuery.sizeOf(context).width
          : context.size?.width ?? MediaQuery.sizeOf(context).width,
      _regions(),
    );
    if (pins.isEmpty) return;
    final active = _activeLevel(pins);
    final pin = pins.firstWhere(
      (item) => item.node.levelNumber == active,
      orElse: () => pins.first,
    );
    final viewport = _scroll.position.viewportDimension;
    final target = (pin.center.dy - viewport / 2)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    _anchored = true;
    _scroll.jumpTo(target);
    _trackCity();
  }

  void _trackCity() {
    if (!_scroll.hasClients) return;
    final box = context.findRenderObject();
    final width = box is RenderBox ? box.size.width : 0.0;
    if (width <= 0) return;
    final pins = _pins(width, _regions());
    if (pins.isEmpty) return;
    final focus = _scroll.offset + _scroll.position.viewportDimension / 2;
    var nearest = pins.first;
    for (final pin in pins) {
      if ((pin.center.dy - focus).abs() < (nearest.center.dy - focus).abs()) {
        nearest = pin;
      }
    }
    final next = _hex(nearest.region.themeColorHex);
    if (next.a == _wash.a &&
        next.r == _wash.r &&
        next.g == _wash.g &&
        next.b == _wash.b) {
      return;
    }
    setState(() => _wash = next);
  }

  void _onCleared(int level, int stars, {Duration clearTime = Duration.zero}) {
    widget.progress.recordWin(level, stars, clearTime: clearTime);
    if (stars > 0 && clearTime > Duration.zero) {
      widget.profile?.recordClearTime(level, clearTime);
    }
  }

  Future<void> _open(_MapPin pin) async {
    if (!pin.node.isUnlocked) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          levelNumber: pin.node.levelNumber,
          title: pin.node.districtName,
          caption: '${pin.region.cityName} · ${pin.node.landmarkHint}',
          onToggleTheme: widget.onToggleTheme,
          onCleared: _onCleared,
          progress: widget.progress,
          profile: widget.profile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final cache = (width * MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(360, 720)
            .toInt();
        return Scaffold(
          backgroundColor: const Color(0xFF0B1A24),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/home/stage.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: cache,
                filterQuality: FilterQuality.low,
                gaplessPlayback: true,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xCC071018),
                      Color.lerp(const Color(0x990B1A24), _wash, 0.28)!,
                      const Color(0xCC071018),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                      child: Row(
                        children: [
                          if (!widget.embedded)
                            Material(
                              color: const Color(0x8810141B),
                              shape: const CircleBorder(),
                              child: IconButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          if (!widget.embedded) const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Bölümler',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                shadows: [
                                  Shadow(
                                    color: Color(0x88000000),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _StarChip(stars: _totalStars()),
                          const SizedBox(width: 8),
                          _GoldChip(
                            gold: widget.progress.gold,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => ShopScreen(
                                    progress: widget.progress,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final regions = _regions();
                          final pins = _pins(constraints.maxWidth, regions);
                          final active = _activeLevel(pins);
                          final height = pins.isEmpty
                              ? 0.0
                              : pins.last.center.dy + _bottom + 64;
                          return SingleChildScrollView(
                            key: const ValueKey('campaign-map-scroll'),
                            controller: _scroll,
                            child: SizedBox(
                              width: constraints.maxWidth,
                              height: height,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _RoutePainter(
                                          pins
                                              .map((pin) => pin.center)
                                              .toList(),
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (final pin in pins) ...[
                                    if (pin.opensRegion)
                                      Positioned(
                                        left: 16,
                                        right: 16,
                                        top: pin.center.dy - 112,
                                        height: 72,
                                        child: _CityPlate(region: pin.region),
                                      ),
                                    Positioned(
                                      left: pin.center.dx - 66,
                                      top: pin.center.dy -
                                          (pin.node.isBoss ? 40 : 32),
                                      width: 132,
                                      child: _DistrictNode(
                                        pin: pin,
                                        active:
                                            pin.node.levelNumber == active,
                                        pulse: _pulse,
                                        onTap: () => _open(pin),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  int _totalStars() {
    var total = 0;
    for (var level = 1; level <= widget.progress.levelCount; level++) {
      total += widget.progress.starsFor(level);
    }
    return total;
  }
}

class _MapPin {
  const _MapPin({
    required this.region,
    required this.node,
    required this.opensRegion,
    required this.center,
  });

  final CityRegion region;
  final LevelNode node;
  final bool opensRegion;
  final Offset center;
}

class _DistrictNode extends StatelessWidget {
  const _DistrictNode({
    required this.pin,
    required this.active,
    required this.pulse,
    required this.onTap,
  });

  final _MapPin pin;
  final bool active;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final node = pin.node;
    final boss = node.isBoss;
    final medium = node.isMedium;
    final size = boss ? 80.0 : 64.0;
    final done = node.starsEarned > 0;
    final locked = !node.isUnlocked;
    final fill = locked
        ? const [Color(0xFF6B7380), Color(0xFF3E4550)]
        : active
            ? const [Color(0xFF7CFF8A), Color(0xFF1E8A4A)]
            : done
                ? const [Color(0xFF7EC8FF), Color(0xFF1E5F9C)]
                : boss
                    ? const [Color(0xFFFF8A7A), Color(0xFFB23A48)]
                    : medium
                        ? const [Color(0xFFFFE082), Color(0xFFC48A1A)]
                        : [
                            Color.lerp(
                              const Color(0xFF7EC8FF),
                              _hex(pin.region.themeColorHex),
                              0.35,
                            )!,
                            const Color(0xFF16324A),
                          ];

    final disc = Container(
      key: ValueKey('campaign-disc-${node.levelNumber}'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 0.95,
          colors: [
            Color.lerp(Colors.white, fill.first, 0.35)!,
            fill.first,
            fill.last,
          ],
          stops: const [0, 0.45, 1],
        ),
        border: Border.all(
          color: locked
              ? const Color(0xFF9AA3AD)
              : const Color(0xFFE8EEF5),
          width: 3.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (locked ? Colors.black : fill.last).withValues(alpha: 0.45),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.all(boss ? 14 : 12),
            child: DistrictMark(
              key: ValueKey('district-art-${node.levelNumber}'),
              district: node.districtName,
              color: locked
                  ? Colors.white.withValues(alpha: 0.35)
                  : Colors.white,
            ),
          ),
          if (locked)
            const Icon(Icons.lock_rounded, color: Colors.white, size: 22),
          if (!locked)
            Positioned(
              bottom: boss ? 8 : 6,
              child: Text(
                '${node.levelNumber}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontSize: boss ? 13 : 11,
                  fontWeight: FontWeight.w900,
                  shadows: const [
                    Shadow(color: Color(0xAA000000), blurRadius: 3),
                  ],
                ),
              ),
            ),
          if (boss && !locked)
            const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.workspace_premium,
                  color: Color(0xFFFFE082),
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );

    return Opacity(
      opacity: locked ? 0.78 : 1,
      child: GestureDetector(
        key: ValueKey('campaign-node-${node.levelNumber}'),
        onTap: locked ? null : onTap,
        child: Column(
          children: [
            if (done)
              Text(
                '★' * node.starsEarned,
                key: ValueKey('campaign-stars-${node.levelNumber}'),
                style: const TextStyle(
                  color: Color(0xFFFFD54F),
                  fontSize: 13,
                  height: 1,
                  shadows: [
                    Shadow(color: Color(0x88000000), blurRadius: 3),
                  ],
                ),
              )
            else
              const SizedBox(height: 13),
            SizedBox(
              width: size + 18,
              height: size + 18,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (active)
                    AnimatedBuilder(
                      key: const ValueKey('campaign-pulse'),
                      animation: pulse,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: 1 + pulse.value * 0.08,
                          child: child,
                        );
                      },
                      child: Container(
                        width: size + 16,
                        height: size + 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xCC7CFF8A),
                            width: 2.4,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x667CFF8A),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  disc,
                  if (active)
                    const Positioned(
                      top: 0,
                      child: Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF2F80ED),
                        size: 22,
                        shadows: [
                          Shadow(color: Color(0x88000000), blurRadius: 4),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '${node.levelNumber}. ${node.districtName}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                shadows: [
                  Shadow(color: Color(0xAA000000), blurRadius: 4),
                ],
              ),
            ),
            if (boss || medium)
              Text(
                boss ? 'Boss' : 'Orta',
                key: ValueKey('tier-${node.levelNumber}'),
                style: TextStyle(
                  color:
                      boss ? const Color(0xFFFF8A7A) : const Color(0xFFE2B15A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final midY = (previous.dy + current.dy) / 2;
      path.cubicTo(previous.dx, midY, current.dx, midY, current.dx, current.dy);
    }

    // Blur yerine katmanlı stroke: kaydırırken donmayı önler.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x44E2B15A),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFD54F),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFF3C4),
    );
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _CityPlate extends StatelessWidget {
  const _CityPlate({required this.region});

  final CityRegion region;

  @override
  Widget build(BuildContext context) {
    final accent = _hex(region.themeColorHex);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            const Color(0xCC0B1A24),
            accent.withValues(alpha: 0.35),
          ],
        ),
        border: Border.all(color: const Color(0xAAE2B15A), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          region.cityName,
          key: ValueKey('campaign-city-${region.cityName}'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            shadows: [
              Shadow(color: Color(0xAA000000), blurRadius: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarChip extends StatelessWidget {
  const _StarChip({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x990B1624),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x66E2B15A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 18),
          const SizedBox(width: 4),
          Text(
            '$stars',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldChip extends StatelessWidget {
  const _GoldChip({required this.gold, required this.onTap});

  final int gold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x990B1624),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('map-shop'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFE2B15A),
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                '$gold',
                key: const ValueKey('map-gold'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _hex(String hex) {
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}
