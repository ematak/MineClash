import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mineclash/storage/hive_star_store.dart';
import 'package:mineclash/ui/campaign_progress.dart';

void main() {
  test('kazanılan yıldızlar kutu kapanıp açılınca durur', () async {
    final dir = await Directory.systemTemp.createTemp('mineclash_stars');
    addTearDown(() async {
      await Hive.close();
      if (dir.existsSync()) await dir.delete(recursive: true);
    });

    Hive.init(dir.path);
    final progress = CampaignProgress.restored(await HiveStarStore.open());
    await progress.recordWin(1, 2);
    await progress.recordWin(1, 1);
    await progress.recordWin(2, 3);
    expect(progress.starsFor(1), 2);
    expect(progress.unlockedLevel, 3);

    await Hive.close();
    Hive.init(dir.path);
    final restored = CampaignProgress.restored(await HiveStarStore.open());
    expect(restored.starsFor(1), 2);
    expect(restored.starsFor(2), 3);
    expect(restored.starsFor(3), 0);
    expect(restored.unlockedLevel, 3);
    expect(restored.isUnlocked(3), isTrue);
    expect(restored.isUnlocked(4), isFalse);
  });
}
