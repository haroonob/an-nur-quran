/// Human-recited, ayah-by-ayah audio *translations* available from the free
/// alquran.cloud / islamic.network CDN. Keyed by the translation's display
/// language (matches TranslationEdition.language in content_service.dart).
///
/// These are real voice recordings of the translation, one file per ayah —
/// distinct from the device text-to-speech fallback used for other languages.
class AudioTranslationEdition {
  final String edition; // alquran.cloud audio edition id
  final String reciter; // who recited it
  const AudioTranslationEdition(this.edition, this.reciter);
}

/// language (as shown on the translation) -> recorded audio-translation edition.
const Map<String, AudioTranslationEdition> kAudioTranslations = {
  'English': AudioTranslationEdition('en.walk', 'Ibrahim Walk (Saheeh Intl)'),
  'Urdu': AudioTranslationEdition('ur.khan', 'Shamshad Ali Khan'),
  'French': AudioTranslationEdition('fr.leclerc', 'Youssouf Leclerc'),
  'Russian': AudioTranslationEdition('ru.kuliev-audio', 'Elmir Kuliev'),
  'Turkish': AudioTranslationEdition('tr.vakfi-audio', 'Diyanet Vakfı'),
  'Chinese': AudioTranslationEdition('zh.chinese', 'Chinese'),
};

/// The recorded audio-translation edition for a language, or null if none
/// exists (then the UI falls back to device text-to-speech).
AudioTranslationEdition? audioTranslationFor(String language) =>
    kAudioTranslations[language];
