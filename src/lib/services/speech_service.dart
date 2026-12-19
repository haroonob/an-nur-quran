import 'package:speech_to_text/speech_to_text.dart';

/// Wraps on-device speech recognition for the "recite-along" mode.
///
/// IMPORTANT: this uses the platform's general-purpose Arabic speech
/// recogniser. It follows your recitation well enough to track your place and
/// highlight matched words, but it is NOT a trained Quranic tajweed/mistake
/// detector. Treat matches as guidance, not correction.
class SpeechService {
  final SpeechToText _stt = SpeechToText();
  bool _available = false;

  /// Optional hooks the UI can set to react to recogniser errors/status.
  void Function(String message)? onError;
  void Function(String status)? onStatus;

  Future<bool> init() async {
    _available = await _stt.initialize(
      onError: (e) => onError?.call(e.errorMsg),
      onStatus: (s) => onStatus?.call(s),
    );
    return _available;
  }

  /// The best Arabic locale id the device lists, or a sensible default so we
  /// still attempt Arabic (online recognition often supports it even when it
  /// is not enumerated here).
  Future<String> bestArabicLocale() async {
    if (!_available) await init();
    try {
      final locales = await _stt.locales();
      final ar = locales.where((l) => l.localeId.toLowerCase().startsWith('ar'));
      if (ar.isNotEmpty) {
        // Prefer ar-SA if present, else the first Arabic locale.
        final sa = ar.where((l) => l.localeId.toLowerCase().contains('sa'));
        return (sa.isNotEmpty ? sa.first : ar.first).localeId;
      }
    } catch (_) {}
    return 'ar-SA';
  }

  bool get isListening => _stt.isListening;

  Future<void> listen({
    required void Function(String recognizedWords, bool finalResult) onResult,
  }) async {
    if (!_available) {
      _available = await init();
      if (!_available) return;
    }
    final locale = await bestArabicLocale();
    await _stt.listen(
      localeId: locale,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        // Keep the session alive across the natural pauses BETWEEN ayahs.
        // Without long pause/listen windows the recogniser ends after the first
        // ayah's silence and recitation appears to "stop after the first ayah".
        // The controller also restarts on done/notListening as a backstop.
        pauseFor: const Duration(seconds: 30),
        listenFor: const Duration(minutes: 5),
        // Prefer online recognition: Arabic is widely supported in the cloud
        // even when no offline language pack is installed on the device.
        onDevice: false,
      ),
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
    );
  }

  Future<void> stop() => _stt.stop();
  Future<void> cancel() => _stt.cancel();
}

/// Normalises Arabic text for fuzzy matching: strips diacritics (tashkeel),
/// tatweel, and unifies alif/hamza/ya/ta-marbuta forms.
String normalizeArabic(String input) {
  final sb = StringBuffer();
  for (final rune in input.runes) {
    final c = String.fromCharCode(rune);
    // Skip Arabic diacritics (harakat) U+064B..U+0652, superscript alef, tatweel
    if ((rune >= 0x064B && rune <= 0x0652) ||
        rune == 0x0670 ||
        rune == 0x0640 ||
        (rune >= 0x06D6 && rune <= 0x06ED)) {
      continue;
    }
    sb.write(c);
  }
  var s = sb.toString();
  s = s
      .replaceAll('آ', 'ا') // آ -> ا
      .replaceAll('أ', 'ا') // أ -> ا
      .replaceAll('إ', 'ا') // إ -> ا
      .replaceAll('ٱ', 'ا') // alef wasla -> ا
      // Ya / alef-maqsura forms, incl. Indo-Pak farsi-yeh & yeh-barree.
      .replaceAll('ى', 'ي')
      .replaceAll('ی', 'ي') // U+06CC farsi yeh -> ي
      .replaceAll('ے', 'ي') // U+06D2 yeh barree -> ي
      .replaceAll('ئ', 'ي') // yeh with hamza -> ي
      // Heh / ta-marbuta forms, incl. Indo-Pak heh variants.
      .replaceAll('ة', 'ه')
      .replaceAll('ۃ', 'ه') // U+06C3 teh marbuta goal -> ه
      .replaceAll('ھ', 'ه') // U+06BE heh doachashmee -> ه
      .replaceAll('ہ', 'ه') // U+06C1 heh goal -> ه
      // Kaf forms.
      .replaceAll('ک', 'ك') // U+06A9 keheh -> ك
      .replaceAll('ك', 'ك')
      // Waw with hamza.
      .replaceAll('ؤ', 'و');
  return s.trim();
}

/// Returns how many leading words of [target] are matched by [spoken],
/// comparing normalised word sequences loosely (in order).
int matchedWordCount(List<String> targetWords, String spoken) {
  final a = alignRecitation(targetWords, spoken);
  return a.reached;
}

/// How many leading words have been recited *correctly and in order*, stopping
/// at the first word not yet said correctly. Unlike [matchedWordCount] this does
/// NOT count skipped or mispronounced words, so missing an ayah keeps it hidden
/// instead of revealing it. This is what drives the Hifz page reveal, so the
/// page only uncovers what your voice has actually reached.
int revealedWordCount(List<String> targetWords, String spoken) {
  final a = alignRecitation(targetWords, spoken);
  var n = 0;
  for (final s in a.states) {
    if (s == WordState.correct) {
      n++;
    } else {
      break;
    }
  }
  return n;
}

/// Per-word recitation status for the live "recite" view.
enum WordState { pending, correct, wrong }

class RecitationAlignment {
  final List<WordState> states; // one per target word
  final int reached; // index up to which the reciter has progressed
  const RecitationAlignment(this.states, this.reached);
}

/// Aligns the reciter's transcript to the target ayah words, classifying each
/// reached word as correct or wrong (mispronounced / skipped). Words beyond the
/// reciter's current position stay `pending` (hidden in the UI).
///
/// Heuristic, order-preserving alignment with a small look-ahead so a single
/// slip doesn't desynchronise the whole ayah. Because it relies on a general
/// Arabic speech recogniser, treat the correct/wrong marks as guidance.
RecitationAlignment alignRecitation(List<String> targetWords, String spoken) {
  final target = targetWords.map(normalizeArabic).toList();
  final spokenWords = normalizeArabic(spoken)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final states = List<WordState>.filled(target.length, WordState.pending);

  int ti = 0, si = 0;
  while (si < spokenWords.length && ti < target.length) {
    final sw = spokenWords[si];
    if (_similar(target[ti], sw)) {
      states[ti] = WordState.correct;
      ti++;
      si++;
      continue;
    }
    // Look ahead: did the reciter skip/mispronounce and land on a later word?
    int found = -1;
    for (int k = 1; k <= 3 && ti + k < target.length; k++) {
      if (_similar(target[ti + k], sw)) {
        found = ti + k;
        break;
      }
    }
    if (found != -1) {
      for (int j = ti; j < found; j++) {
        states[j] = WordState.wrong; // skipped or mispronounced
      }
      states[found] = WordState.correct;
      ti = found + 1;
      si++;
    } else {
      // Spoken word matches neither the expected word nor the next few: it is
      // noise, the basmala/ta'awwudh recited before the ayah, a filler, or a
      // recogniser slip. Skip the spoken token WITHOUT charging the target —
      // the page simply waits at the current word instead of falsely flagging
      // it red and freezing. (Genuine skipped ayahs are still caught above,
      // where a *later* target word matches.)
      si++;
    }
  }
  return RecitationAlignment(states, ti);
}

bool _similar(String a, String b) {
  if (a == b) return true;
  if (a.isEmpty || b.isEmpty) return false;
  if (a.contains(b) || b.contains(a)) return true;
  // Levenshtein within a small tolerance for short recogniser slips.
  final d = _levenshtein(a, b);
  return d <= (a.length <= 4 ? 1 : 2);
}

int _levenshtein(String a, String b) {
  final m = a.length, n = b.length;
  final dp = List<int>.generate(n + 1, (j) => j);
  for (int i = 1; i <= m; i++) {
    int prev = dp[0];
    dp[0] = i;
    for (int j = 1; j <= n; j++) {
      final tmp = dp[j];
      dp[j] = a[i - 1] == b[j - 1]
          ? prev
          : 1 + [prev, dp[j], dp[j - 1]].reduce((x, y) => x < y ? x : y);
      prev = tmp;
    }
  }
  return dp[n];
}
