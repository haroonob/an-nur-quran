import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-speech for translation / tafsir text, so a user can *hear* the
/// meaning of an ayah in their own language. Device TTS only — no network.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _init = false;

  /// Edition language name (as stored in ContentService) -> BCP-47 locale.
  static const Map<String, String> _locales = {
    'English': 'en-US',
    'Urdu': 'ur-PK',
    'Arabic': 'ar-SA',
    'French': 'fr-FR',
    'Indonesian': 'id-ID',
    'Spanish': 'es-ES',
    'Bengali': 'bn-BD',
    'Turkish': 'tr-TR',
    'Hindi': 'hi-IN',
    'German': 'de-DE',
    'Russian': 'ru-RU',
    'Chinese': 'zh-CN',
  };

  /// Can we at least try to speak this language on this device?
  static String localeFor(String language) => _locales[language] ?? 'en-US';

  Future<void> _ensure() async {
    if (_init) return;
    await _tts.awaitSpeakCompletion(true);
    _init = true;
  }

  /// Speaks [text] in the given [language]. Returns false if the device has no
  /// voice for that language (the caller can then show a hint).
  Future<bool> speak(String text, {String language = 'English'}) async {
    if (text.trim().isEmpty) return false;
    await _ensure();
    final locale = localeFor(language);
    var available = true;
    try {
      final ok = await _tts.isLanguageAvailable(locale);
      available = ok == true;
      await _tts.setLanguage(locale);
    } catch (_) {
      available = false;
    }
    await _tts.stop();
    await _tts.speak(text);
    return available;
  }

  Future<void> stop() => _tts.stop();
}
