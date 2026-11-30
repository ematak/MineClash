import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// Ses ve titreşim. Oyun içi ipuçları buradan bakar.
class PlaySettings extends ChangeNotifier {
  PlaySettings._();

  static final PlaySettings instance = PlaySettings._();
  static const boxName = 'mineclash_settings';

  bool sound = true;
  bool vibration = true;

  Future<void> restore() async {
    try {
      final box = Hive.isBoxOpen(boxName)
          ? Hive.box<bool>(boxName)
          : await Hive.openBox<bool>(boxName);
      sound = box.get('sound', defaultValue: true) ?? true;
      vibration = box.get('vibration', defaultValue: true) ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setSound(bool value) async {
    sound = value;
    notifyListeners();
    await _put('sound', value);
  }

  Future<void> setVibration(bool value) async {
    vibration = value;
    notifyListeners();
    await _put('vibration', value);
  }

  Future<void> _put(String key, bool value) async {
    try {
      final box = Hive.isBoxOpen(boxName)
          ? Hive.box<bool>(boxName)
          : await Hive.openBox<bool>(boxName);
      await box.put(key, value);
    } catch (_) {}
  }
}
