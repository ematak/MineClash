/// Günlük tur + giriş zinciri kuralları.
abstract final class DailyChallenge {
  static const goldReward = 50;

  /// 7 günlük giriş hediyesi: her gün belirgin artar, kopunca 1. güne döner.
  /// Yaklaşık ×1.6 büyüyen basamak (10 → 180).
  static const loginLadder = <int>[10, 16, 26, 42, 68, 110, 180];

  static const weekLength = 7;

  /// Yerel takvim günü anahtarı (`yyyy-MM-dd`).
  static String dateKey([DateTime? now]) {
    final day = _dateOnly(now ?? DateTime.now());
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$date';
  }

  static DateTime parseKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static DateTime _dateOnly(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  /// Aynı günde herkes aynı tahtayı görür.
  static int seedFor([DateTime? now]) {
    final day = _dateOnly(now ?? DateTime.now());
    return day.year * 10000 + day.month * 100 + day.day;
  }

  /// ~2–3 dk bant: 12–18 (boss yok).
  static int levelFor([DateTime? now]) {
    final day = _dateOnly(now ?? DateTime.now());
    final dayOfYear = day.difference(DateTime(day.year)).inDays;
    return 12 + dayOfYear % 7;
  }

  static int loginGoldForStreak(int streak) {
    if (streak < 1) return loginLadder.first;
    final index = (streak - 1).clamp(0, loginLadder.length - 1);
    return loginLadder[index];
  }

  /// Bugün dahil geriye 7 gün (solda eski, sağda bugün).
  static List<DateTime> weekDays([DateTime? now]) {
    final today = _dateOnly(now ?? DateTime.now());
    return [
      for (var i = weekLength - 1; i >= 0; i--)
        today.subtract(Duration(days: i)),
    ];
  }

  static String weekdayShort(DateTime day) {
    const names = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return names[(day.weekday - 1) % 7];
  }

  /// Dün müydü?
  static bool isYesterday(String? key, DateTime now) {
    if (key == null || key.isEmpty) return false;
    return key == dateKey(now.subtract(const Duration(days: 1)));
  }

  static bool isSameDay(String? key, DateTime now) {
    if (key == null || key.isEmpty) return false;
    return key == dateKey(now);
  }
}

enum DailyDayKind { cleared, missed, todayOpen, todayDone }

class DailyStripDay {
  const DailyStripDay({
    required this.day,
    required this.kind,
  });

  final DateTime day;
  final DailyDayKind kind;

  String get key => DailyChallenge.dateKey(day);
}
