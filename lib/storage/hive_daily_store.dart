import 'package:hive/hive.dart';

import '../ui/daily_challenge.dart';
import 'daily_store.dart';

/// Günlük durum (`mineclash_daily`).
class HiveDailyStore extends DailyStore {
  HiveDailyStore._(this._box) {
    _clearedDates = _readCleared();
    final streak = _box.get(loginStreakKey);
    _loginStreak = streak is int && streak > 0 ? streak : 1;
    final open = _box.get(lastOpenDateKey);
    if (open is String) _lastOpenDate = open;
    final claim = _box.get(loginClaimDateKey);
    if (claim is String) _loginClaimDate = claim;
  }

  static const boxName = 'mineclash_daily';
  static const clearedDatesKey = 'clearedDates';
  static const clearedDateKey = 'clearedDate'; // eski tek gün anahtarı
  static const loginStreakKey = 'loginStreak';
  static const lastOpenDateKey = 'lastOpenDate';
  static const loginClaimDateKey = 'loginClaimDate';

  final Box<dynamic> _box;
  late Set<String> _clearedDates;
  var _loginStreak = 1;
  String? _lastOpenDate;
  String? _loginClaimDate;

  static Future<HiveDailyStore> open() async {
    final box = Hive.isBoxOpen(boxName)
        ? Hive.box<dynamic>(boxName)
        : await Hive.openBox<dynamic>(boxName);
    return HiveDailyStore._(box);
  }

  Set<String> _readCleared() {
    final raw = _box.get(clearedDatesKey);
    final out = <String>{};
    if (raw is List) {
      for (final item in raw) {
        if (item is String && item.isNotEmpty) out.add(item);
      }
    }
    final legacy = _box.get(clearedDateKey);
    if (legacy is String && legacy.isNotEmpty) out.add(legacy);
    return out;
  }

  Future<void> _persist() async {
    try {
      await _box.put(clearedDatesKey, _clearedDates.toList()..sort());
      await _box.put(loginStreakKey, _loginStreak);
      if (_lastOpenDate != null) await _box.put(lastOpenDateKey, _lastOpenDate);
      if (_loginClaimDate != null) {
        await _box.put(loginClaimDateKey, _loginClaimDate);
      }
      await _box.flush();
    } catch (_) {}
  }

  @override
  bool isClearedToday([DateTime? now]) {
    return _clearedDates.contains(DailyChallenge.dateKey(now));
  }

  @override
  bool isClearedOn(DateTime day) {
    return _clearedDates.contains(DailyChallenge.dateKey(day));
  }

  @override
  Future<void> markClearedToday([DateTime? now]) async {
    final key = DailyChallenge.dateKey(now);
    if (_clearedDates.contains(key)) return;
    _clearedDates.add(key);
    _pruneCleared(now ?? DateTime.now());
    notifyListeners();
    await _persist();
  }

  void _pruneCleared(DateTime now) {
    final cutoff = DailyChallenge.dateKey(now.subtract(const Duration(days: 40)));
    _clearedDates.removeWhere((key) => key.compareTo(cutoff) < 0);
  }

  @override
  Future<void> syncLoginStreak([DateTime? now]) async {
    final day = now ?? DateTime.now();
    final today = DailyChallenge.dateKey(day);
    if (_lastOpenDate == today) return;
    if (DailyChallenge.isYesterday(_lastOpenDate, day)) {
      _loginStreak = (_loginStreak + 1).clamp(1, DailyChallenge.loginLadder.length);
    } else {
      _loginStreak = 1;
    }
    _lastOpenDate = today;
    notifyListeners();
    await _persist();
  }

  @override
  int loginStreak([DateTime? now]) {
    final day = now ?? DateTime.now();
    if (_lastOpenDate == null) return 1;
    if (DailyChallenge.isSameDay(_lastOpenDate, day) ||
        DailyChallenge.isYesterday(_lastOpenDate, day)) {
      return _loginStreak;
    }
    return 1;
  }

  @override
  bool isLoginClaimedToday([DateTime? now]) {
    return DailyChallenge.isSameDay(_loginClaimDate, now ?? DateTime.now());
  }

  @override
  int loginGoldAvailable([DateTime? now]) {
    final day = now ?? DateTime.now();
    if (isLoginClaimedToday(day)) return 0;
    return DailyChallenge.loginGoldForStreak(loginStreak(day));
  }

  @override
  Future<int> claimLoginGift([DateTime? now]) async {
    final day = now ?? DateTime.now();
    await syncLoginStreak(day);
    if (isLoginClaimedToday(day)) return 0;
    final gold = DailyChallenge.loginGoldForStreak(_loginStreak);
    _loginClaimDate = DailyChallenge.dateKey(day);
    notifyListeners();
    await _persist();
    return gold;
  }

  @override
  List<DailyStripDay> weekStrip([DateTime? now]) {
    final day = now ?? DateTime.now();
    final today = DateTime(day.year, day.month, day.day);
    return [
      for (final d in DailyChallenge.weekDays(day))
        DailyStripDay(
          day: d,
          kind: _kindFor(d, today),
        ),
    ];
  }

  DailyDayKind _kindFor(DateTime d, DateTime today) {
    final isToday = d.year == today.year &&
        d.month == today.month &&
        d.day == today.day;
    final cleared = isClearedOn(d);
    if (isToday) {
      return cleared ? DailyDayKind.todayDone : DailyDayKind.todayOpen;
    }
    if (d.isAfter(today)) return DailyDayKind.missed;
    return cleared ? DailyDayKind.cleared : DailyDayKind.missed;
  }
}
