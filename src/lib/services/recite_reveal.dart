import 'package:flutter/foundation.dart';

import 'speech_service.dart';
import 'quran_asr_service.dart';

/// Drives word-by-word reveal of a Mushaf page as the user recites.
///
/// The page gives an ordered list of *matchable* word texts (ayah words only —
/// headers, basmallah and ayah-number markers are not included). As the
/// listener recognises speech, [revealedCount] advances and the page shows that
/// many leading words. The reciter can never un-reveal by mis-speaking; the
/// count only moves forward (via recitation, the Hint button, or Peek).
class ReciteRevealController extends ChangeNotifier {
  /// When true (and the Quran model is downloaded), recitation is recognised
  /// by the on-device Quran-specific engine instead of the generic recogniser.
  /// Set from settings before listening starts.
  static bool useQuranEngine = false;

  final SpeechService _speech = SpeechService();
  final QuranAsrService _quran = QuranAsrService();

  List<String> _words = const [];
  List<WordState> _states = const []; // latest per-word alignment
  int _revealed = 0;
  bool _listening = false;
  bool _peek = false; // temporary: reveal everything (peek)
  String _committed = ''; // transcript from finalised results
  String _heard = ''; // latest raw transcript (for the on-screen "heard" line)
  bool _usingQuranEngine = false; // which recogniser is actually running
  String _error = '';

  int get total => _words.length;
  int get revealedCount => _peek ? _words.length : _revealed;
  bool get isListening => _listening;
  bool get peeking => _peek;
  String get error => _error;

  /// The most recent recognised text, so the UI can show the reciter exactly
  /// what the microphone heard (ends the guesswork when nothing reveals).
  String get heard => _heard;

  /// True when the on-device Quran-specific engine is the one running (vs. the
  /// generic Android recogniser used as fallback).
  bool get usingQuranEngine => _usingQuranEngine;

  /// Per-word state for the Nazra "verify" view (all words visible, coloured).
  WordState stateOf(int matchIndex) =>
      matchIndex < _states.length ? _states[matchIndex] : WordState.pending;

  /// The matchable word at [matchIndex] has been recited correctly.
  bool isCorrect(int matchIndex) =>
      matchIndex < _states.length && _states[matchIndex] == WordState.correct;

  /// True if the matchable word at [matchIndex] (0-based) should be visible.
  bool isRevealed(int matchIndex) => matchIndex < revealedCount;

  /// True only for the single word the reciter is currently on, when they just
  /// said it incorrectly. Limited to the current position so a mistake flags
  /// exactly one word in red instead of cascading down the page.
  bool isWrong(int matchIndex) =>
      !_peek &&
      matchIndex == _revealed &&
      matchIndex < _states.length &&
      _states[matchIndex] == WordState.wrong;

  /// Set the page's matchable words. Resets progress.
  void setWords(List<String> words) {
    _words = words;
    _states = const [];
    _revealed = 0;
    _committed = '';
    _heard = '';
    _peek = false;
    notifyListeners();
  }

  void reset() {
    _states = const [];
    _revealed = 0;
    _committed = '';
    _heard = '';
    _peek = false;
    notifyListeners();
  }

  /// Reveal one more word (a hint when memory fails).
  void hint() {
    if (_revealed < _words.length) {
      _revealed++;
      notifyListeners();
    }
  }

  /// Briefly reveal the whole page, then hide again (unless already recited).
  void peek(bool on) {
    _peek = on;
    notifyListeners();
  }

  Future<void> toggleListen() async {
    if (_listening) {
      await stop();
    } else {
      await start();
    }
  }

  /// Run the running transcript through the aligner: reveal the leading run of
  /// correctly-recited words and record per-word states (for the red flag).
  void _applyTranscript(String transcript) {
    _heard = transcript.trim();
    final a = alignRecitation(_words, transcript);
    _states = a.states;
    // Reveal up to the furthest correctly-recited word. A single isolated slip
    // (one word the recogniser mis-heard) is bridged so the page keeps moving
    // with the voice, but a genuine skip — two or more non-correct words in a
    // row, e.g. a whole missed ayah — stops the reveal there.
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
    if (reveal > _revealed) _revealed = reveal;
    notifyListeners();
  }

  Future<void> start() async {
    if (_listening) return;
    _error = '';
    _heard = '';
    _usingQuranEngine = false;
    // Beta: on-device Quran-specific recogniser, if enabled and ready.
    if (useQuranEngine) {
      final ok = await _quran.start((text) => _applyTranscript(text));
      if (ok) {
        _usingQuranEngine = true;
        _listening = true;
        notifyListeners();
        return;
      }
      // Fall through to the generic recogniser if the Quran engine failed.
    }
    _speech.onError = (m) {
      _error = m;
      _listening = false;
      notifyListeners();
    };
    _speech.onStatus = (s) {
      // Recogniser pauses between phrases; restart to keep following a long
      // recitation until the user stops.
      if (s == 'done' || s == 'notListening') {
        if (_listening) _restart();
      }
    };
    _listening = true;
    notifyListeners();
    await _listenOnce();
  }

  Future<void> _restart() async {
    if (!_listening) return;
    await _listenOnce();
  }

  Future<void> _listenOnce() async {
    await _speech.listen(onResult: (words, isFinal) {
      // Align the running transcript (committed + current phrase) to the page.
      final transcript = '$_committed $words'.trim();
      _applyTranscript(transcript);
      if (isFinal) {
        _committed = transcript;
      }
    });
  }

  Future<void> stop() async {
    _listening = false;
    await _speech.stop();
    await _quran.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    _speech.cancel();
    _quran.dispose();
    super.dispose();
  }
}
