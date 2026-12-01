import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mineclash/duel/firebase_duel_backend.dart';

import 'ads/admob_ads_service.dart';
import 'ads/ads.dart';
import 'notifications/daily_reminders.dart';
import 'ranking/firebase_ranking.dart';
import 'storage/daily_store.dart';
import 'storage/hive_daily_store.dart';
import 'storage/hive_profile_store.dart';
import 'storage/hive_star_store.dart';
import 'storage/hive_wallet_store.dart';
import 'storage/memory_daily_store.dart';
import 'ui/board_palette.dart';
import 'ui/campaign_progress.dart';
import 'ui/home_screen.dart';
import 'ui/play_settings.dart';
import 'ui/player_profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
    return true;
  };

  Ads.install(AdMobAdsService());
  final boot = await _loadBoot();
  try {
    await boot.daily.syncLoginStreak();
  } catch (error, stack) {
    debugPrint('Login streak sync failed: $error\n$stack');
  }
  try {
    await PlaySettings.instance.restore();
  } catch (error, stack) {
    debugPrint('PlaySettings restore failed: $error\n$stack');
  }

  runApp(
    MineClashApp(
      progress: boot.progress,
      daily: boot.daily,
      profile: boot.profile,
    ),
  );

  // AdMob / bildirimler açılışı kilitlemesin.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(() async {
      try {
        await Ads.instance.warmUp();
      } catch (error, stack) {
        debugPrint('Ads warmUp failed: $error\n$stack');
      }
      try {
        await DailyReminders.instance.start();
      } catch (error, stack) {
        debugPrint('DailyReminders failed: $error\n$stack');
      }
    }());
  });
}

class _Boot {
  const _Boot({
    required this.progress,
    required this.daily,
    required this.profile,
  });

  final CampaignProgress progress;
  final DailyStore daily;
  final PlayerProfile profile;
}

Future<_Boot> _loadBoot() async {
  try {
    await Hive.initFlutter();
    return _Boot(
      progress: CampaignProgress.restored(
        await HiveStarStore.open(),
        wallet: await HiveWalletStore.open(),
      ),
      daily: await HiveDailyStore.open(),
      profile: PlayerProfile(
        store: await HiveProfileStore.open(),
        ranking: FirebaseRanking(),
      ),
    );
  } catch (error, stack) {
    debugPrint('Progress load failed: $error\n$stack');
    return _Boot(
      progress: CampaignProgress(),
      daily: MemoryDailyStore(),
      profile: PlayerProfile(ranking: FirebaseRanking()),
    );
  }
}

class MineClashApp extends StatefulWidget {
  const MineClashApp({
    super.key,
    required this.progress,
    this.daily,
    this.profile,
  });

  final CampaignProgress progress;
  final DailyStore? daily;
  final PlayerProfile? profile;

  @override
  State<MineClashApp> createState() => _MineClashAppState();
}

class _MineClashAppState extends State<MineClashApp> {
  ThemeMode _mode = ThemeMode.system;

  void _toggleTheme() {
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final darkNow =
        _mode == ThemeMode.dark || (_mode == ThemeMode.system && platformDark);
    setState(() {
      _mode = darkNow ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MineClash',
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      theme: _theme(Brightness.light, BoardPalette.light.background),
      darkTheme: _theme(Brightness.dark, BoardPalette.dark.background),
      home: HomeScreen(
        progress: widget.progress,
        daily: widget.daily,
        profile: widget.profile,
        onToggleTheme: _toggleTheme,
        duels: FirebaseDuelBackend(),
      ),
    );
  }
}

ThemeData _theme(Brightness brightness, Color background) {
  final seed = const Color(0xFF2C7A9B);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
  );
}
