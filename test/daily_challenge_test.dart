import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/storage/memory_daily_store.dart';
import 'package:mineclash/ui/daily_challenge.dart';

void main() {
  test('aynı gün aynı seed ve seviye bandı verir', () {
    final day = DateTime(2026, 12, 1);
    expect(DailyChallenge.dateKey(day), '2026-12-01');
    expect(DailyChallenge.seedFor(day), 20261201);
    final level = DailyChallenge.levelFor(day);
    expect(level, inInclusiveRange(12, 18));
    expect(level % 10, isNot(0));
  });

  test('giriş hediyesi zincirle artar', () {
    expect(DailyChallenge.loginGoldForStreak(1), 10);
    expect(DailyChallenge.loginGoldForStreak(2), 16);
    expect(DailyChallenge.loginGoldForStreak(7), 180);
    expect(
      DailyChallenge.loginGoldForStreak(8),
      DailyChallenge.loginGoldForStreak(7),
    );
    expect(
      DailyChallenge.loginGoldForStreak(3),
      greaterThan(DailyChallenge.loginGoldForStreak(2)),
    );
  });

  test('ardışık açılış streak büyütür, atlama sıfırlar', () async {
    final store = MemoryDailyStore();
    final day1 = DateTime(2026, 6, 10);
    final day2 = DateTime(2026, 6, 11);
    final day4 = DateTime(2026, 6, 13);

    await store.syncLoginStreak(day1);
    expect(store.loginStreak(day1), 1);
    expect(await store.claimLoginGift(day1), 10);
    expect(await store.claimLoginGift(day1), 0);

    await store.syncLoginStreak(day2);
    expect(store.loginStreak(day2), 2);
    expect(await store.claimLoginGift(day2), 16);

    await store.syncLoginStreak(day4);
    expect(store.loginStreak(day4), 1);
    expect(await store.claimLoginGift(day4), 10);
  });

  test('hafta şeridi 7 gün ve bugünü işaretler', () {
    final store = MemoryDailyStore();
    final today = DateTime(2026, 6, 15);
    store.clearedDates.add(DailyChallenge.dateKey(today.subtract(const Duration(days: 1))));
    final strip = store.weekStrip(today);
    expect(strip, hasLength(7));
    expect(strip.last.day.day, 15);
    expect(strip.last.kind, DailyDayKind.todayOpen);
    expect(strip[strip.length - 2].kind, DailyDayKind.cleared);
  });

  test('günlük store günde bir kez tamamlanır', () async {
    final store = MemoryDailyStore();
    final day = DateTime(2026, 6, 15);
    expect(store.isClearedToday(day), isFalse);
    await store.markClearedToday(day);
    expect(store.isClearedToday(day), isTrue);
    expect(store.isClearedToday(DateTime(2026, 6, 16)), isFalse);
  });
}
