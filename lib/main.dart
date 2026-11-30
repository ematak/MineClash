import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mineclash/duel/firebase_duel_backend.dart';

import 'ads/admob_ads_service.dart';
import 'ads/ads.dart';
import 'storage/hive_star_store.dart';
import 'storage/hive_wallet_store.dart';
import 'ui/board_palette.dart';
import 'ui/campaign_progress.dart';
import 'ui/home_screen.dart';
import 'ui/play_settings.dart';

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
  final progress = await _loadProgress();
  try {
    await PlaySettings.instance.restore();
  } catch (error, stack) {
    debugPrint('PlaySettings restore failed: $error\n$stack');
  }

  runApp(MineClashApp(progress: progress));

  // AdMob bazı cihazlarda açılışta çökertmesin diye ilk kareden sonra.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(() async {
      try {
        await Ads.instance.warmUp();
      } catch (error, stack) {
        debugPrint('Ads warmUp failed: $error\n$stack');
      }
    }());
  });
}

Future<CampaignProgress> _loadProgress() async {
  try {
    await Hive.initFlutter();
    return CampaignProgress.restored(
      await HiveStarStore.open(),
      wallet: await HiveWalletStore.open(),
    );
  } catch (error, stack) {
    debugPrint('Progress load failed: $error\n$stack');
    return CampaignProgress();
  }
}

class MineClashApp extends StatefulWidget {
  const MineClashApp({super.key, required this.progress});

  final CampaignProgress progress;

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
