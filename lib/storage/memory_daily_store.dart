import '../ui/daily_challenge.dart';
import 'daily_store.dart';

/// Testlerde Hive olmadan günlük durum.
class MemoryDailyStore extends DailyStore {
  final Set<String> clearedDates = {};
  var streak = 1;
  String? lastOpenDate;
  String? loginClaimDate;

  @override
  bool isClearedToday([DateTime? now]) {
    return clearedDates.contains(DailyChallenge.dateKey(now));
  }

  @override
  bool isClearedOn(DateTime day) {
    return clearedDates.contains(DailyChallenge.dateKey(day));
  }

  @override
  Future<void> markClearedToday([DateTime? now]) async {
    final key = DailyChallenge.dateKey(now);
    if (clearedDates.contains(key)) return;
    clearedDates.add(key);
    notifyListeners();
  }

  @override
  Future<void> syncLoginStreak([DateTime? now]) async {
    final day = now ?? DateTime.now();
    final today = DailyChallenge.dateKey(day);
    if (lastOpenDate == today) return;
    if (DailyChallenge.isYesterday(lastOpenDate, day)) {
      streak = (streak + 1).clamp(1, DailyChallenge.loginLadder.length);
    } else {
      streak = 1;
    }
    lastOpenDate = today;
    notifyListeners();
  }

  @override
  int loginStreak([DateTime? now]) {
    final day = now ?? DateTime.now();
    if (lastOpenDate == null) return 1;
    if (DailyChallenge.isSameDay(lastOpenDate, day) ||
        DailyChallenge.isYesterday(lastOpenDate, day)) {
      return streak;
    }
    return 1;
  }

  @override
  bool isLoginClaimedToday([DateTime? now]) {
    return DailyChallenge.isSameDay(loginClaimDate, now ?? DateTime.now());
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
    final gold = DailyChallenge.loginGoldForStreak(streak);
    loginClaimDate = DailyChallenge.dateKey(day);
    notifyListeners();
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
          kind: () {
            final isToday = d.year == today.year &&
                d.month == today.month &&
                d.day == today.day;
            final cleared = isClearedOn(d);
            if (isToday) {
              return cleared ? DailyDayKind.todayDone : DailyDayKind.todayOpen;
            }
            return cleared ? DailyDayKind.cleared : DailyDayKind.missed;
          }(),
        ),
    ];
  }
}
