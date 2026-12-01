import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mineclash/duel/duel_backend.dart';
import 'package:mineclash/mineclash.dart' hide LevelNode;

import '../storage/daily_store.dart';
import '../storage/memory_daily_store.dart';
import 'campaign_map_screen.dart';
import 'campaign_progress.dart';
import 'daily_hub_screen.dart';
import 'duel_lobby_screen.dart';
import 'game_screen.dart';
import 'home_monument.dart';
import 'home_nav_icons.dart';
import 'play_settings.dart';
import 'player_profile.dart';
import 'profile_screen.dart';
import 'shop_screen.dart';

/// Açılış sahnesi. Sahne görseli yerinde kalır; menü anında değişir.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.progress,
    this.onToggleTheme,
    this.duels,
    this.cities = const SampleCityRepository(),
    this.daily,
    this.profile,
  });

  final CampaignProgress progress;
  final VoidCallback? onToggleTheme;
  final DuelBackend? duels;
  final CityRegionRepository cities;
  final DailyStore? daily;
  final PlayerProfile? profile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _Section { shop, duel, map, settings }

class _HomeScreenState extends State<HomeScreen> {
  final ValueNotifier<_Section?> _section = ValueNotifier(null);
  late final DailyStore _daily = widget.daily ?? MemoryDailyStore();
  late final PlayerProfile _profile = widget.profile ?? PlayerProfile();
  late final Widget _shopPage = ShopScreen(
    progress: widget.progress,
    embedded: true,
  );
  late final Widget _mapPage = CampaignMapScreen(
    progress: widget.progress,
    onToggleTheme: widget.onToggleTheme,
    embedded: true,
    profile: _profile,
  );
  late final Widget _settingsPage = const _SettingsDesk();
  Widget? _duelPage;

  @override
  void initState() {
    super.initState();
    _daily.addListener(_onDaily);
    _daily.syncLoginStreak();
    final duels = widget.duels;
    if (duels != null) {
      _duelPage = DuelLobbyScreen(backend: duels, embedded: true);
    }
  }

  void _onDaily() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _daily.removeListener(_onDaily);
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

  void _onLevelCleared(int level, int stars, {Duration clearTime = Duration.zero}) {
    widget.progress.recordWin(level, stars, clearTime: clearTime);
    if (stars > 0 && clearTime > Duration.zero) {
      _profile.recordClearTime(level, clearTime);
    }
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ProfileScreen(profile: _profile),
      ),
    );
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
          onCleared: _onLevelCleared,
          progress: widget.progress,
          profile: _profile,
        ),
      ),
    );
  }

  void _openDailyHub() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => DailyHubScreen(
          progress: widget.progress,
          daily: _daily,
          onToggleTheme: widget.onToggleTheme,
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
              bottom: MediaQuery.paddingOf(context).bottom + 122,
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
      backgroundColor: const Color(0xFF0B1A2A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: HomeMonument()),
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
                  final width = MediaQuery.sizeOf(context).width;
                  return SafeArea(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Offstage(
                          offstage: section != null,
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
                                child: ListenableBuilder(
                                  listenable: _profile,
                                  builder: (context, _) {
                                    return _PlayerStatsHeader(
                                      stars: _stars,
                                      gold: widget.progress.gold,
                                      displayName: _profile.displayName,
                                      onShop: () => _select(_Section.shop),
                                      onProfile: _openProfile,
                                    );
                                  },
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 6,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: math.min(400, width),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _CurrentLevelCard(
                                            spot: spot,
                                            onPlay: _playCampaign,
                                          ),
                                          const SizedBox(height: 12),
                                          _DailyButton(
                                            cleared: _daily.isClearedToday(),
                                            giftReady:
                                                _daily.loginGoldAvailable() > 0,
                                            streak: _daily.loginStreak(),
                                            onOpen: _openDailyHub,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 120),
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
                          child: _BottomNavigationMenu(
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

String _formatCount(int value) {
  final raw = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final fromEnd = raw.length - i;
    buf.write(raw[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  return buf.toString();
}

class _PlayerStatsHeader extends StatelessWidget {
  const _PlayerStatsHeader({
    required this.stars,
    required this.gold,
    required this.displayName,
    required this.onShop,
    required this.onProfile,
  });

  final int stars;
  final int gold;
  final String displayName;
  final VoidCallback onShop;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProfileAvatarButton(
          name: displayName,
          onTap: onProfile,
        ),
        const SizedBox(width: 10),
        const Expanded(child: _GameLogo()),
        const SizedBox(width: 8),
        _HomeStarChip(stars: stars),
        const SizedBox(width: 8),
        _HomeGoldChip(
          key: const ValueKey('home-gold-chip'),
          gold: gold,
          onTap: onShop,
        ),
      ],
    );
  }
}

class _GameLogo extends StatelessWidget {
  const _GameLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Mine',
                    style: TextStyle(
                      color: const Color(0xFFFFD54F),
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: 0.2,
                      shadows: _shadows,
                    ),
                  ),
                  TextSpan(
                    text: 'Clash',
                    style: TextStyle(
                      color: const Color(0xFFF5F7FA),
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: 0.2,
                      shadows: _shadows,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              left: 2,
              top: -12,
              child: Icon(
                Icons.workspace_premium_rounded,
                color: Color(0xFFFFD54F),
                size: 18,
                shadows: [
                  Shadow(color: Color(0x88000000), blurRadius: 3, offset: Offset(0, 1)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFFCDD2)),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TurkishMark(size: 12),
              SizedBox(width: 5),
              Text(
                'TÜRKİYE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const _shadows = [
    Shadow(color: Color(0xCC000000), offset: Offset(0, 2), blurRadius: 3),
  ];
}

class _TurkishMark extends StatelessWidget {
  const _TurkishMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * 1.5, size),
      painter: _CrescentPainter(),
    );
  }
}

class _CrescentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(size.width * 0.38, size.height * 0.5), size.height * 0.42, white);
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.45),
      size.height * 0.34,
      Paint()..color = const Color(0xFFE53935),
    );
    final star = Path();
    final c = Offset(size.width * 0.72, size.height * 0.42);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final p = Offset(c.dx + math.cos(a) * size.height * 0.22, c.dy + math.sin(a) * size.height * 0.22);
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(star, white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HomeStarChip extends StatelessWidget {
  const _HomeStarChip({required this.stars});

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
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 18),
          const SizedBox(width: 4),
          Text(
            _formatCount(stars),
            key: const ValueKey('home-stars'),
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

class _HomeGoldChip extends StatelessWidget {
  const _HomeGoldChip({
    super.key,
    required this.gold,
    required this.onTap,
  });

  final int gold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x990B1624),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFE2B15A),
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                _formatCount(gold),
                key: const ValueKey('home-gold'),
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

class _ProfileAvatarButton extends StatelessWidget {
  const _ProfileAvatarButton({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('home-profile'),
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: name,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFE082), Color(0xFFC48A1A)],
              ),
              border: Border.all(color: const Color(0xFFFFF3C4), width: 1.6),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.person_rounded,
                color: Color(0xFF2A1A06),
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrentLevelCard extends StatelessWidget {
  const _CurrentLevelCard({required this.spot, required this.onPlay});

  final _Resume spot;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final city = (spot.city ?? 'MineClash').toUpperCase();
    final district = spot.district ?? 'Bölüm ${spot.level}';
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.fromLTRB(18, 30, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF2182C48), Color(0xF20A1524)],
            ),
            border: Border.all(color: const Color(0xFFE2B15A), width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0x99000000), blurRadius: 20, offset: Offset(0, 12)),
            ],
          ),
          child: Column(
            children: [
              Text(
                city,
                key: const ValueKey('home-city'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFF4F7FB),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.6,
                ),
              ),
              Text(
                district,
                key: const ValueKey('home-district'),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFB7C6D6),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'BÖLÜM ${spot.level}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFD54F),
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                  letterSpacing: 1.4,
                  shadows: [
                    Shadow(color: Color(0x88000000), offset: Offset(0, 2), blurRadius: 4),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _PlayButton(spot: spot, onPlay: onPlay),
              const SizedBox(height: 10),
              Text(
                '— Bölüm ${spot.level}\'ye Devam Et —',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xCCE8EEF5),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
              ),
              border: Border.all(color: const Color(0xFFFFCDD2), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3)),
              ],
            ),
            child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 22),
          ),
        ),
      ],
    );
  }
}

class _DailyButton extends StatelessWidget {
  const _DailyButton({
    required this.cleared,
    required this.giftReady,
    required this.streak,
    required this.onOpen,
  });

  final bool cleared;
  final bool giftReady;
  final int streak;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final label = giftReady
        ? 'Günlük · Hediye hazır'
        : cleared
            ? 'Günlük · Seri $streak'
            : 'Günlük · Bugün';
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('home-daily'),
          onTap: onOpen,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            width: 220,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xAA122536),
              border: Border.all(
                color: giftReady ? const Color(0xFFE2B15A) : const Color(0x55FFFFFF),
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFFFF3D0),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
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
  static const _lip = 7.0;
  var _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final sunk = _pressed ? _lip : 0.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66E2B15A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Semantics(
        button: true,
        label: 'OYNA · Bölüm ${widget.spot.level}',
        child: GestureDetector(
          key: const ValueKey('home-play'),
          onTapDown: (_) => _setPressed(true),
          onTapCancel: () => _setPressed(false),
          onTapUp: (_) {
            _setPressed(false);
            widget.onPlay();
          },
          child: SizedBox(
            width: double.infinity,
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
                      color: Color(0xFF8A5A08),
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
                          Color(0xFFFFF3B0),
                          Color(0xFFFFD54F),
                          Color(0xFFE2A218),
                        ],
                        stops: [0, 0.5, 1],
                      ),
                      border: Border.all(color: const Color(0xFFFFF8D6), width: 1.6),
                    ),
                    child: const Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 14,
                          right: 14,
                          top: 5,
                          height: 14,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xAAFFFFFF), Color(0x00FFFFFF)],
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'OYNA',
                              style: TextStyle(
                                color: Color(0xFF2A2110),
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                                height: 1,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.play_arrow_rounded, color: Color(0xFF2A2110), size: 32),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavigationMenu extends StatefulWidget {
  const _BottomNavigationMenu({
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
  State<_BottomNavigationMenu> createState() => _BottomNavigationMenuState();
}

class _BottomNavigationMenuState extends State<_BottomNavigationMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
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
  void didUpdateWidget(covariant _BottomNavigationMenu oldWidget) {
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
        HomeNavIcon icon,
        bool enabled,
        VoidCallback onTap
      })> get _items => [
        (
          slot: 0,
          key: 'home-shop',
          label: 'Mağaza',
          icon: HomeNavIcon.shop,
          enabled: true,
          onTap: widget.onShop,
        ),
        (
          slot: 1,
          key: 'home-duel',
          label: 'Online 1v1',
          icon: HomeNavIcon.duel,
          enabled: widget.duelEnabled,
          onTap: widget.onDuel,
        ),
        (
          slot: 2,
          key: 'home-stage',
          label: 'Ana sayfa',
          icon: HomeNavIcon.home,
          enabled: true,
          onTap: widget.onHome,
        ),
        (
          slot: 3,
          key: 'home-chapters',
          label: 'Bölümler',
          icon: HomeNavIcon.chapters,
          enabled: true,
          onTap: widget.onChapters,
        ),
        (
          slot: 4,
          key: 'home-settings',
          label: 'Ayarlar',
          icon: HomeNavIcon.settings,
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
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xF2162A44), Color(0xF20A1524)],
              ),
              border: Border.all(color: const Color(0x77E2B15A), width: 1.5),
              boxShadow: const [
                BoxShadow(color: Color(0x99000000), blurRadius: 18, offset: Offset(0, 8)),
              ],
            ),
            child: SizedBox(
              height: 108,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                child: Row(
                  children: [
                    for (final item in _items)
                      Expanded(
                        child: _NavigationItem(
                          key: ValueKey(item.key),
                          label: item.label,
                          icon: item.icon,
                          onTap: item.enabled ? item.onTap : null,
                          active: (item.slot == 2 && widget.selected == null) ||
                              (widget.selected != null && widget.slot == item.slot),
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
}

class _NavigationItem extends StatefulWidget {
  const _NavigationItem({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    required this.active,
  });

  final String label;
  final HomeNavIcon icon;
  final VoidCallback? onTap;
  final bool active;

  @override
  State<_NavigationItem> createState() => _NavigationItemState();
}

class _NavigationItemState extends State<_NavigationItem> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final scale = (active ? 1.08 : 1.0) * (_pressed ? 0.92 : 1.0);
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: scale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: active ? 56 : 48,
                height: active ? 56 : 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: active
                        ? const [Color(0xFFFFE082), Color(0xFFC48A1A)]
                        : const [Color(0xFF243B55), Color(0xFF132436)],
                  ),
                  border: Border.all(
                    color: active ? const Color(0xFFFFF3C4) : const Color(0x55FFFFFF),
                    width: active ? 2.2 : 1.1,
                  ),
                  boxShadow: [
                    if (active)
                      const BoxShadow(
                        color: Color(0xAAE2B15A),
                        blurRadius: 16,
                        spreadRadius: 1,
                      )
                    else
                      const BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                  ],
                ),
                child: Center(
                  child: HomeNavGlyph(widget.icon, active: active, size: active ? 30 : 26),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: active ? const Color(0xFFFFE082) : const Color(0xFFE8EEF5),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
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
