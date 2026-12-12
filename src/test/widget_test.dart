import 'package:flutter_test/flutter_test.dart';

import 'package:hifzapp/data/quran_data.dart';

void main() {
  test('Quran metadata is complete and consistent', () {
    expect(kSurahs.length, kTotalSurahs);
    final totalAyahs = kSurahs.fold<int>(0, (s, e) => s + e.ayahCount);
    expect(totalAyahs, kTotalAyahs);
    // Surahs are numbered 1..114 in order.
    for (int i = 0; i < kSurahs.length; i++) {
      expect(kSurahs[i].number, i + 1);
    }
  });
}
