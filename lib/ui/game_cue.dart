import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mineclash/audio/soft_tone.dart';
import 'package:mineclash/ui/play_settings.dart';

/// Kare, bayrak ve bölüm geçişinin sesi ile dokunsal karşılığı.
abstract interface class GameCue {
  static GameCue shared = SoftGameCue();

  void cellRevealed();

  void flagPlaced();

  void levelOpened();

  void levelCleared();
}

class SoftGameCue implements GameCue {
  AudioPlayer? _player;

  @override
  void cellRevealed() {
    _haptic(HapticFeedback.selectionClick);
    _play(SoftTone.reveal);
  }

  @override
  void flagPlaced() {
    _haptic(HapticFeedback.lightImpact);
    _play(SoftTone.flag);
  }

  @override
  void levelOpened() {
    _haptic(HapticFeedback.selectionClick);
    _play(SoftTone.levelOpen);
  }

  @override
  void levelCleared() {
    _haptic(HapticFeedback.mediumImpact);
    _play(SoftTone.levelClear);
  }

  void _haptic(Future<void> Function() feedback) {
    if (!PlaySettings.instance.vibration) return;
    feedback().then<void>((_) {}, onError: (_) {});
  }

  void _play(Uint8List wav) {
    if (!PlaySettings.instance.sound || _underTest) return;
    _start(wav);
  }

  Future<void> _start(Uint8List wav) async {
    try {
      final player =
          _player ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.55);
      await player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  bool get _underTest {
    final name = WidgetsBinding.instance.runtimeType.toString();
    return name.contains('Test');
  }
}
