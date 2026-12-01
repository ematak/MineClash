import 'package:flutter/foundation.dart';

import '../ui/daily_challenge.dart';

/// Günlük challenge + giriş zinciri durumu.
abstract class DailyStore extends ChangeNotifier {
  bool isClearedToday([DateTime? now]);

  bool isClearedOn(DateTime day);

  Future<void> markClearedToday([DateTime? now]);

  /// Açılışta streak güncelle (ödül vermez).
  Future<void> syncLoginStreak([DateTime? now]);

  int loginStreak([DateTime? now]);

  bool isLoginClaimedToday([DateTime? now]);

  /// Bugün alınabilir hediye; alındıysa 0.
  int loginGoldAvailable([DateTime? now]);

  /// Hediye verir; verilen altını döner (0 = yok / alındı).
  Future<int> claimLoginGift([DateTime? now]);

  List<DailyStripDay> weekStrip([DateTime? now]);
}
