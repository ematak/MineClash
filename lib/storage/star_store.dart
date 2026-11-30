/// Bölüm başına kazanılan yıldızlar. Anahtar bölüm numarasıdır.
abstract class StarStore {
  Map<int, int> readAll();

  Future<void> write(int level, int stars);
}
