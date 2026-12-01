import 'package:flutter_test/flutter_test.dart';
import 'package:mineclash/storage/memory_profile_store.dart';
import 'package:mineclash/ui/player_profile.dart';

void main() {
  test('kullanıcı adı ve daha iyi süre kaydı', () async {
    final profile = PlayerProfile(store: MemoryProfileStore());
    expect(profile.displayName, 'Kaşif');

    await profile.setDisplayName('  Mustafa  ');
    expect(profile.displayName, 'Mustafa');

    await profile.recordClearTime(1, const Duration(seconds: 42));
    expect(profile.bestSecondsFor(1), 42);

    await profile.recordClearTime(1, const Duration(seconds: 50));
    expect(profile.bestSecondsFor(1), 42);

    await profile.recordClearTime(1, const Duration(seconds: 30));
    expect(profile.bestSecondsFor(1), 30);
    expect(profile.records.first.level, 1);
  });

  test('bölüm sırası süreye göre hesaplanır', () {
    final profile = PlayerProfile(store: MemoryProfileStore());
    // HızlıAyşe 28s — 25s ile 1. sıra
    expect(profile.placeForClear(1, const Duration(seconds: 25)), 1);
    // 100s ile hayaletlerin çoğu daha hızlı
    expect(profile.placeForClear(1, const Duration(seconds: 100)), greaterThan(1));
  });

  test('genel sıralamada level ve saniye vardır', () async {
    final profile = PlayerProfile(store: MemoryProfileStore());
    await profile.recordClearTime(3, const Duration(seconds: 50));
    final board = profile.leaderboard();
    expect(board.any((e) => e.isPlayer && e.level == 3 && e.seconds == 50), isTrue);
    expect(board.every((e) => e.level > 0 && e.seconds > 0), isTrue);

    final levelBoard = profile.leaderboardForLevel(3);
    expect(levelBoard.any((e) => e.isPlayer), isTrue);
    expect(levelRankMessage(2), contains('2. sırada'));
  });
}
