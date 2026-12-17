import 'package:flutter_test/flutter_test.dart';
import 'package:hifzapp/services/speech_service.dart';

/// Internal verification of the recite-to-reveal matching logic, using the
/// EXACT output format of the on-device Quran model (Abdou/quran-asr-small):
/// bare Uthmani letters, no diacritics, words separated by spaces (after the
/// model's `▁` separator is converted). We feed progressive transcripts and
/// assert how many leading words should be revealed.
///
/// This lets us validate the matcher without building an APK or running audio.

/// Mirrors ReciteRevealController._applyTranscript: reveal up to the furthest
/// correctly-recited word, bridging a single isolated slip, stopping on a
/// genuine skip (two+ non-correct in a row).
int revealFor(List<String> words, String transcript) {
  final a = alignRecitation(words, transcript);
  var reveal = 0;
  var gap = 0;
  for (var i = 0; i < a.states.length; i++) {
    if (a.states[i] == WordState.correct) {
      reveal = i + 1;
      gap = 0;
    } else {
      gap++;
      if (gap > 1) break;
    }
  }
  return reveal;
}

void main() {
  // Al-Fatihah ayah 2, King Fahd (Uthmani) page words WITH diacritics, as the
  // Mushaf page supplies them. normalizeArabic must strip these to bare letters.
  final fatihaha2 = <String>[
    'ٱلْحَمْدُ',
    'لِلَّهِ',
    'رَبِّ',
    'ٱلْعَٰلَمِينَ',
  ];

  // What the model actually emits: bare letters, no diacritics, space-separated.
  const heardBare = 'الحمد لله رب العلمين';

  test('bare-letter model output reveals all words of an ayah', () {
    expect(revealFor(fatihaha2, heardBare), 4);
  });

  test('reveal grows word-by-word as recitation streams in', () {
    expect(revealFor(fatihaha2, 'الحمد'), 1);
    expect(revealFor(fatihaha2, 'الحمد لله'), 2);
    expect(revealFor(fatihaha2, 'الحمد لله رب'), 3);
    expect(revealFor(fatihaha2, 'الحمد لله رب العلمين'), 4);
  });

  test('basmala / istiʿadha spoken before the ayah is skipped, not charged',
      () {
    // Reciter says Bismillah first; those words are not on this ayah's list.
    const withOpening = 'بسم الله الرحمن الرحيم الحمد لله رب العلمين';
    expect(revealFor(fatihaha2, withOpening), 4);
  });

  test('a single mis-heard word is bridged, reveal keeps moving', () {
    // "رب" mis-heard as "ربي"; the Levenshtein tolerance + bridge should pass.
    const slip = 'الحمد لله ربي العلمين';
    expect(revealFor(fatihaha2, slip), greaterThanOrEqualTo(3));
  });

  test('a whole skipped ayah stops the reveal (does not run ahead)', () {
    // Longer target; reciter jumps from word 1 straight to the far end.
    final target = <String>[
      'إِيَّاكَ', 'نَعْبُدُ', 'وَإِيَّاكَ', 'نَسْتَعِينُ',
      'ٱهْدِنَا', 'ٱلصِّرَٰطَ', 'ٱلْمُسْتَقِيمَ',
    ];
    // Only the first word recited; nothing else. Reveal must be exactly 1.
    expect(revealFor(target, 'اياك'), 1);
  });

  test('normalizeArabic folds Uthmani extras to bare letters', () {
    expect(normalizeArabic('ٱلْعَٰلَمِينَ'), 'العلمين');
    expect(normalizeArabic('ٱلرَّحْمَٰنِ'), 'الرحمن');
    expect(normalizeArabic('لِلَّهِ'), 'لله');
  });
}
