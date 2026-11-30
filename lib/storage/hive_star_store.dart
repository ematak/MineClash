import 'package:hive/hive.dart';

import 'star_store.dart';

/// Yıldızları `mineclash_stars` kutusunda tutar.
///
/// [Hive.init] veya `Hive.initFlutter` bu kutudan önce çağrılmış olmalıdır.
class HiveStarStore implements StarStore {
  HiveStarStore._(this._box);

  static const boxName = 'mineclash_stars';

  final Box<int> _box;

  static Future<HiveStarStore> open() async {
    final box = Hive.isBoxOpen(boxName)
        ? Hive.box<int>(boxName)
        : await Hive.openBox<int>(boxName);
    return HiveStarStore._(box);
  }

  @override
  Map<int, int> readAll() {
    final stars = <int, int>{};
    for (final key in _box.keys) {
      final level = key is int ? key : int.tryParse('$key');
      final value = _box.get(key);
      if (level == null || value is! int || value <= 0) continue;
      stars[level] = value.clamp(1, 3);
    }
    return stars;
  }

  @override
  Future<void> write(int level, int stars) async {
    await _box.put(level, stars.clamp(1, 3));
    await _box.flush();
  }
}
