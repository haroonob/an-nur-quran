// Metadata for all 114 surahs of the Quran.
// Fields: number, Arabic name, English name, English translation of the name,
// total ayah count, revelation type (Meccan/Medinan).

class SurahInfo {
  final int number;
  final String nameArabic;
  final String nameEnglish;
  final String nameTranslation;
  final int ayahCount;
  final String revelationType;

  const SurahInfo({
    required this.number,
    required this.nameArabic,
    required this.nameEnglish,
    required this.nameTranslation,
    required this.ayahCount,
    required this.revelationType,
  });
}

// Total ayahs in the Quran = 6236
const int kTotalAyahs = 6236;
const int kTotalSurahs = 114;

const List<SurahInfo> kSurahs = [
  SurahInfo(number: 1, nameArabic: 'الفاتحة', nameEnglish: 'Al-Fatihah', nameTranslation: 'The Opener', ayahCount: 7, revelationType: 'Meccan'),
  SurahInfo(number: 2, nameArabic: 'البقرة', nameEnglish: 'Al-Baqarah', nameTranslation: 'The Cow', ayahCount: 286, revelationType: 'Medinan'),
  SurahInfo(number: 3, nameArabic: 'آل عمران', nameEnglish: 'Ali \'Imran', nameTranslation: 'Family of Imran', ayahCount: 200, revelationType: 'Medinan'),
  SurahInfo(number: 4, nameArabic: 'النساء', nameEnglish: 'An-Nisa', nameTranslation: 'The Women', ayahCount: 176, revelationType: 'Medinan'),
  SurahInfo(number: 5, nameArabic: 'المائدة', nameEnglish: 'Al-Ma\'idah', nameTranslation: 'The Table Spread', ayahCount: 120, revelationType: 'Medinan'),
  SurahInfo(number: 6, nameArabic: 'الأنعام', nameEnglish: 'Al-An\'am', nameTranslation: 'The Cattle', ayahCount: 165, revelationType: 'Meccan'),
  SurahInfo(number: 7, nameArabic: 'الأعراف', nameEnglish: 'Al-A\'raf', nameTranslation: 'The Heights', ayahCount: 206, revelationType: 'Meccan'),
  SurahInfo(number: 8, nameArabic: 'الأنفال', nameEnglish: 'Al-Anfal', nameTranslation: 'The Spoils of War', ayahCount: 75, revelationType: 'Medinan'),
  SurahInfo(number: 9, nameArabic: 'التوبة', nameEnglish: 'At-Tawbah', nameTranslation: 'The Repentance', ayahCount: 129, revelationType: 'Medinan'),
  SurahInfo(number: 10, nameArabic: 'يونس', nameEnglish: 'Yunus', nameTranslation: 'Jonah', ayahCount: 109, revelationType: 'Meccan'),
  SurahInfo(number: 11, nameArabic: 'هود', nameEnglish: 'Hud', nameTranslation: 'Hud', ayahCount: 123, revelationType: 'Meccan'),
  SurahInfo(number: 12, nameArabic: 'يوسف', nameEnglish: 'Yusuf', nameTranslation: 'Joseph', ayahCount: 111, revelationType: 'Meccan'),
  SurahInfo(number: 13, nameArabic: 'الرعد', nameEnglish: 'Ar-Ra\'d', nameTranslation: 'The Thunder', ayahCount: 43, revelationType: 'Medinan'),
  SurahInfo(number: 14, nameArabic: 'إبراهيم', nameEnglish: 'Ibrahim', nameTranslation: 'Abraham', ayahCount: 52, revelationType: 'Meccan'),
  SurahInfo(number: 15, nameArabic: 'الحجر', nameEnglish: 'Al-Hijr', nameTranslation: 'The Rocky Tract', ayahCount: 99, revelationType: 'Meccan'),
  SurahInfo(number: 16, nameArabic: 'النحل', nameEnglish: 'An-Nahl', nameTranslation: 'The Bee', ayahCount: 128, revelationType: 'Meccan'),
  SurahInfo(number: 17, nameArabic: 'الإسراء', nameEnglish: 'Al-Isra', nameTranslation: 'The Night Journey', ayahCount: 111, revelationType: 'Meccan'),
  SurahInfo(number: 18, nameArabic: 'الكهف', nameEnglish: 'Al-Kahf', nameTranslation: 'The Cave', ayahCount: 110, revelationType: 'Meccan'),
  SurahInfo(number: 19, nameArabic: 'مريم', nameEnglish: 'Maryam', nameTranslation: 'Mary', ayahCount: 98, revelationType: 'Meccan'),
  SurahInfo(number: 20, nameArabic: 'طه', nameEnglish: 'Taha', nameTranslation: 'Ta-Ha', ayahCount: 135, revelationType: 'Meccan'),
  SurahInfo(number: 21, nameArabic: 'الأنبياء', nameEnglish: 'Al-Anbiya', nameTranslation: 'The Prophets', ayahCount: 112, revelationType: 'Meccan'),
  SurahInfo(number: 22, nameArabic: 'الحج', nameEnglish: 'Al-Hajj', nameTranslation: 'The Pilgrimage', ayahCount: 78, revelationType: 'Medinan'),
  SurahInfo(number: 23, nameArabic: 'المؤمنون', nameEnglish: 'Al-Mu\'minun', nameTranslation: 'The Believers', ayahCount: 118, revelationType: 'Meccan'),
  SurahInfo(number: 24, nameArabic: 'النور', nameEnglish: 'An-Nur', nameTranslation: 'The Light', ayahCount: 64, revelationType: 'Medinan'),
  SurahInfo(number: 25, nameArabic: 'الفرقان', nameEnglish: 'Al-Furqan', nameTranslation: 'The Criterion', ayahCount: 77, revelationType: 'Meccan'),
  SurahInfo(number: 26, nameArabic: 'الشعراء', nameEnglish: 'Ash-Shu\'ara', nameTranslation: 'The Poets', ayahCount: 227, revelationType: 'Meccan'),
  SurahInfo(number: 27, nameArabic: 'النمل', nameEnglish: 'An-Naml', nameTranslation: 'The Ant', ayahCount: 93, revelationType: 'Meccan'),
  SurahInfo(number: 28, nameArabic: 'القصص', nameEnglish: 'Al-Qasas', nameTranslation: 'The Stories', ayahCount: 88, revelationType: 'Meccan'),
  SurahInfo(number: 29, nameArabic: 'العنكبوت', nameEnglish: 'Al-\'Ankabut', nameTranslation: 'The Spider', ayahCount: 69, revelationType: 'Meccan'),
  SurahInfo(number: 30, nameArabic: 'الروم', nameEnglish: 'Ar-Rum', nameTranslation: 'The Romans', ayahCount: 60, revelationType: 'Meccan'),
  SurahInfo(number: 31, nameArabic: 'لقمان', nameEnglish: 'Luqman', nameTranslation: 'Luqman', ayahCount: 34, revelationType: 'Meccan'),
  SurahInfo(number: 32, nameArabic: 'السجدة', nameEnglish: 'As-Sajdah', nameTranslation: 'The Prostration', ayahCount: 30, revelationType: 'Meccan'),
  SurahInfo(number: 33, nameArabic: 'الأحزاب', nameEnglish: 'Al-Ahzab', nameTranslation: 'The Combined Forces', ayahCount: 73, revelationType: 'Medinan'),
  SurahInfo(number: 34, nameArabic: 'سبأ', nameEnglish: 'Saba', nameTranslation: 'Sheba', ayahCount: 54, revelationType: 'Meccan'),
  SurahInfo(number: 35, nameArabic: 'فاطر', nameEnglish: 'Fatir', nameTranslation: 'Originator', ayahCount: 45, revelationType: 'Meccan'),
  SurahInfo(number: 36, nameArabic: 'يس', nameEnglish: 'Ya-Sin', nameTranslation: 'Ya Sin', ayahCount: 83, revelationType: 'Meccan'),
  SurahInfo(number: 37, nameArabic: 'الصافات', nameEnglish: 'As-Saffat', nameTranslation: 'Those who set the Ranks', ayahCount: 182, revelationType: 'Meccan'),
  SurahInfo(number: 38, nameArabic: 'ص', nameEnglish: 'Sad', nameTranslation: 'The Letter Saad', ayahCount: 88, revelationType: 'Meccan'),
  SurahInfo(number: 39, nameArabic: 'الزمر', nameEnglish: 'Az-Zumar', nameTranslation: 'The Troops', ayahCount: 75, revelationType: 'Meccan'),
  SurahInfo(number: 40, nameArabic: 'غافر', nameEnglish: 'Ghafir', nameTranslation: 'The Forgiver', ayahCount: 85, revelationType: 'Meccan'),
  SurahInfo(number: 41, nameArabic: 'فصلت', nameEnglish: 'Fussilat', nameTranslation: 'Explained in Detail', ayahCount: 54, revelationType: 'Meccan'),
  SurahInfo(number: 42, nameArabic: 'الشورى', nameEnglish: 'Ash-Shuraa', nameTranslation: 'The Consultation', ayahCount: 53, revelationType: 'Meccan'),
  SurahInfo(number: 43, nameArabic: 'الزخرف', nameEnglish: 'Az-Zukhruf', nameTranslation: 'The Ornaments of Gold', ayahCount: 89, revelationType: 'Meccan'),
  SurahInfo(number: 44, nameArabic: 'الدخان', nameEnglish: 'Ad-Dukhan', nameTranslation: 'The Smoke', ayahCount: 59, revelationType: 'Meccan'),
  SurahInfo(number: 45, nameArabic: 'الجاثية', nameEnglish: 'Al-Jathiyah', nameTranslation: 'The Crouching', ayahCount: 37, revelationType: 'Meccan'),
  SurahInfo(number: 46, nameArabic: 'الأحقاف', nameEnglish: 'Al-Ahqaf', nameTranslation: 'The Wind-Curved Sandhills', ayahCount: 35, revelationType: 'Meccan'),
  SurahInfo(number: 47, nameArabic: 'محمد', nameEnglish: 'Muhammad', nameTranslation: 'Muhammad', ayahCount: 38, revelationType: 'Medinan'),
  SurahInfo(number: 48, nameArabic: 'الفتح', nameEnglish: 'Al-Fath', nameTranslation: 'The Victory', ayahCount: 29, revelationType: 'Medinan'),
  SurahInfo(number: 49, nameArabic: 'الحجرات', nameEnglish: 'Al-Hujurat', nameTranslation: 'The Rooms', ayahCount: 18, revelationType: 'Medinan'),
  SurahInfo(number: 50, nameArabic: 'ق', nameEnglish: 'Qaf', nameTranslation: 'The Letter Qaf', ayahCount: 45, revelationType: 'Meccan'),
  SurahInfo(number: 51, nameArabic: 'الذاريات', nameEnglish: 'Adh-Dhariyat', nameTranslation: 'The Winnowing Winds', ayahCount: 60, revelationType: 'Meccan'),
  SurahInfo(number: 52, nameArabic: 'الطور', nameEnglish: 'At-Tur', nameTranslation: 'The Mount', ayahCount: 49, revelationType: 'Meccan'),
  SurahInfo(number: 53, nameArabic: 'النجم', nameEnglish: 'An-Najm', nameTranslation: 'The Star', ayahCount: 62, revelationType: 'Meccan'),
  SurahInfo(number: 54, nameArabic: 'القمر', nameEnglish: 'Al-Qamar', nameTranslation: 'The Moon', ayahCount: 55, revelationType: 'Meccan'),
  SurahInfo(number: 55, nameArabic: 'الرحمن', nameEnglish: 'Ar-Rahman', nameTranslation: 'The Beneficent', ayahCount: 78, revelationType: 'Medinan'),
  SurahInfo(number: 56, nameArabic: 'الواقعة', nameEnglish: 'Al-Waqi\'ah', nameTranslation: 'The Inevitable', ayahCount: 96, revelationType: 'Meccan'),
  SurahInfo(number: 57, nameArabic: 'الحديد', nameEnglish: 'Al-Hadid', nameTranslation: 'The Iron', ayahCount: 29, revelationType: 'Medinan'),
  SurahInfo(number: 58, nameArabic: 'المجادلة', nameEnglish: 'Al-Mujadila', nameTranslation: 'The Pleading Woman', ayahCount: 22, revelationType: 'Medinan'),
  SurahInfo(number: 59, nameArabic: 'الحشر', nameEnglish: 'Al-Hashr', nameTranslation: 'The Exile', ayahCount: 24, revelationType: 'Medinan'),
  SurahInfo(number: 60, nameArabic: 'الممتحنة', nameEnglish: 'Al-Mumtahanah', nameTranslation: 'She that is to be examined', ayahCount: 13, revelationType: 'Medinan'),
  SurahInfo(number: 61, nameArabic: 'الصف', nameEnglish: 'As-Saff', nameTranslation: 'The Ranks', ayahCount: 14, revelationType: 'Medinan'),
  SurahInfo(number: 62, nameArabic: 'الجمعة', nameEnglish: 'Al-Jumu\'ah', nameTranslation: 'The Congregation', ayahCount: 11, revelationType: 'Medinan'),
  SurahInfo(number: 63, nameArabic: 'المنافقون', nameEnglish: 'Al-Munafiqun', nameTranslation: 'The Hypocrites', ayahCount: 11, revelationType: 'Medinan'),
  SurahInfo(number: 64, nameArabic: 'التغابن', nameEnglish: 'At-Taghabun', nameTranslation: 'The Mutual Disillusion', ayahCount: 18, revelationType: 'Medinan'),
  SurahInfo(number: 65, nameArabic: 'الطلاق', nameEnglish: 'At-Talaq', nameTranslation: 'The Divorce', ayahCount: 12, revelationType: 'Medinan'),
  SurahInfo(number: 66, nameArabic: 'التحريم', nameEnglish: 'At-Tahrim', nameTranslation: 'The Prohibition', ayahCount: 12, revelationType: 'Medinan'),
  SurahInfo(number: 67, nameArabic: 'الملك', nameEnglish: 'Al-Mulk', nameTranslation: 'The Sovereignty', ayahCount: 30, revelationType: 'Meccan'),
  SurahInfo(number: 68, nameArabic: 'القلم', nameEnglish: 'Al-Qalam', nameTranslation: 'The Pen', ayahCount: 52, revelationType: 'Meccan'),
  SurahInfo(number: 69, nameArabic: 'الحاقة', nameEnglish: 'Al-Haqqah', nameTranslation: 'The Reality', ayahCount: 52, revelationType: 'Meccan'),
  SurahInfo(number: 70, nameArabic: 'المعارج', nameEnglish: 'Al-Ma\'arij', nameTranslation: 'The Ascending Stairways', ayahCount: 44, revelationType: 'Meccan'),
  SurahInfo(number: 71, nameArabic: 'نوح', nameEnglish: 'Nuh', nameTranslation: 'Noah', ayahCount: 28, revelationType: 'Meccan'),
  SurahInfo(number: 72, nameArabic: 'الجن', nameEnglish: 'Al-Jinn', nameTranslation: 'The Jinn', ayahCount: 28, revelationType: 'Meccan'),
  SurahInfo(number: 73, nameArabic: 'المزمل', nameEnglish: 'Al-Muzzammil', nameTranslation: 'The Enshrouded One', ayahCount: 20, revelationType: 'Meccan'),
  SurahInfo(number: 74, nameArabic: 'المدثر', nameEnglish: 'Al-Muddaththir', nameTranslation: 'The Cloaked One', ayahCount: 56, revelationType: 'Meccan'),
  SurahInfo(number: 75, nameArabic: 'القيامة', nameEnglish: 'Al-Qiyamah', nameTranslation: 'The Resurrection', ayahCount: 40, revelationType: 'Meccan'),
  SurahInfo(number: 76, nameArabic: 'الإنسان', nameEnglish: 'Al-Insan', nameTranslation: 'The Man', ayahCount: 31, revelationType: 'Medinan'),
  SurahInfo(number: 77, nameArabic: 'المرسلات', nameEnglish: 'Al-Mursalat', nameTranslation: 'The Emissaries', ayahCount: 50, revelationType: 'Meccan'),
  SurahInfo(number: 78, nameArabic: 'النبأ', nameEnglish: 'An-Naba', nameTranslation: 'The Tidings', ayahCount: 40, revelationType: 'Meccan'),
  SurahInfo(number: 79, nameArabic: 'النازعات', nameEnglish: 'An-Nazi\'at', nameTranslation: 'Those who drag forth', ayahCount: 46, revelationType: 'Meccan'),
  SurahInfo(number: 80, nameArabic: 'عبس', nameEnglish: '\'Abasa', nameTranslation: 'He Frowned', ayahCount: 42, revelationType: 'Meccan'),
  SurahInfo(number: 81, nameArabic: 'التكوير', nameEnglish: 'At-Takwir', nameTranslation: 'The Overthrowing', ayahCount: 29, revelationType: 'Meccan'),
  SurahInfo(number: 82, nameArabic: 'الانفطار', nameEnglish: 'Al-Infitar', nameTranslation: 'The Cleaving', ayahCount: 19, revelationType: 'Meccan'),
  SurahInfo(number: 83, nameArabic: 'المطففين', nameEnglish: 'Al-Mutaffifin', nameTranslation: 'The Defrauding', ayahCount: 36, revelationType: 'Meccan'),
  SurahInfo(number: 84, nameArabic: 'الانشقاق', nameEnglish: 'Al-Inshiqaq', nameTranslation: 'The Sundering', ayahCount: 25, revelationType: 'Meccan'),
  SurahInfo(number: 85, nameArabic: 'البروج', nameEnglish: 'Al-Buruj', nameTranslation: 'The Mansions of the Stars', ayahCount: 22, revelationType: 'Meccan'),
  SurahInfo(number: 86, nameArabic: 'الطارق', nameEnglish: 'At-Tariq', nameTranslation: 'The Morning Star', ayahCount: 17, revelationType: 'Meccan'),
  SurahInfo(number: 87, nameArabic: 'الأعلى', nameEnglish: 'Al-A\'la', nameTranslation: 'The Most High', ayahCount: 19, revelationType: 'Meccan'),
  SurahInfo(number: 88, nameArabic: 'الغاشية', nameEnglish: 'Al-Ghashiyah', nameTranslation: 'The Overwhelming', ayahCount: 26, revelationType: 'Meccan'),
  SurahInfo(number: 89, nameArabic: 'الفجر', nameEnglish: 'Al-Fajr', nameTranslation: 'The Dawn', ayahCount: 30, revelationType: 'Meccan'),
  SurahInfo(number: 90, nameArabic: 'البلد', nameEnglish: 'Al-Balad', nameTranslation: 'The City', ayahCount: 20, revelationType: 'Meccan'),
  SurahInfo(number: 91, nameArabic: 'الشمس', nameEnglish: 'Ash-Shams', nameTranslation: 'The Sun', ayahCount: 15, revelationType: 'Meccan'),
  SurahInfo(number: 92, nameArabic: 'الليل', nameEnglish: 'Al-Layl', nameTranslation: 'The Night', ayahCount: 21, revelationType: 'Meccan'),
  SurahInfo(number: 93, nameArabic: 'الضحى', nameEnglish: 'Ad-Duhaa', nameTranslation: 'The Morning Hours', ayahCount: 11, revelationType: 'Meccan'),
  SurahInfo(number: 94, nameArabic: 'الشرح', nameEnglish: 'Ash-Sharh', nameTranslation: 'The Relief', ayahCount: 8, revelationType: 'Meccan'),
  SurahInfo(number: 95, nameArabic: 'التين', nameEnglish: 'At-Tin', nameTranslation: 'The Fig', ayahCount: 8, revelationType: 'Meccan'),
  SurahInfo(number: 96, nameArabic: 'العلق', nameEnglish: 'Al-\'Alaq', nameTranslation: 'The Clot', ayahCount: 19, revelationType: 'Meccan'),
  SurahInfo(number: 97, nameArabic: 'القدر', nameEnglish: 'Al-Qadr', nameTranslation: 'The Power', ayahCount: 5, revelationType: 'Meccan'),
  SurahInfo(number: 98, nameArabic: 'البينة', nameEnglish: 'Al-Bayyinah', nameTranslation: 'The Clear Proof', ayahCount: 8, revelationType: 'Medinan'),
  SurahInfo(number: 99, nameArabic: 'الزلزلة', nameEnglish: 'Az-Zalzalah', nameTranslation: 'The Earthquake', ayahCount: 8, revelationType: 'Medinan'),
  SurahInfo(number: 100, nameArabic: 'العاديات', nameEnglish: 'Al-\'Adiyat', nameTranslation: 'The Courser', ayahCount: 11, revelationType: 'Meccan'),
  SurahInfo(number: 101, nameArabic: 'القارعة', nameEnglish: 'Al-Qari\'ah', nameTranslation: 'The Calamity', ayahCount: 11, revelationType: 'Meccan'),
  SurahInfo(number: 102, nameArabic: 'التكاثر', nameEnglish: 'At-Takathur', nameTranslation: 'The Rivalry in world increase', ayahCount: 8, revelationType: 'Meccan'),
  SurahInfo(number: 103, nameArabic: 'العصر', nameEnglish: 'Al-\'Asr', nameTranslation: 'The Declining Day', ayahCount: 3, revelationType: 'Meccan'),
  SurahInfo(number: 104, nameArabic: 'الهمزة', nameEnglish: 'Al-Humazah', nameTranslation: 'The Traducer', ayahCount: 9, revelationType: 'Meccan'),
  SurahInfo(number: 105, nameArabic: 'الفيل', nameEnglish: 'Al-Fil', nameTranslation: 'The Elephant', ayahCount: 5, revelationType: 'Meccan'),
  SurahInfo(number: 106, nameArabic: 'قريش', nameEnglish: 'Quraysh', nameTranslation: 'Quraysh', ayahCount: 4, revelationType: 'Meccan'),
  SurahInfo(number: 107, nameArabic: 'الماعون', nameEnglish: 'Al-Ma\'un', nameTranslation: 'The Small Kindnesses', ayahCount: 7, revelationType: 'Meccan'),
  SurahInfo(number: 108, nameArabic: 'الكوثر', nameEnglish: 'Al-Kawthar', nameTranslation: 'The Abundance', ayahCount: 3, revelationType: 'Meccan'),
  SurahInfo(number: 109, nameArabic: 'الكافرون', nameEnglish: 'Al-Kafirun', nameTranslation: 'The Disbelievers', ayahCount: 6, revelationType: 'Meccan'),
  SurahInfo(number: 110, nameArabic: 'النصر', nameEnglish: 'An-Nasr', nameTranslation: 'The Divine Support', ayahCount: 3, revelationType: 'Medinan'),
  SurahInfo(number: 111, nameArabic: 'المسد', nameEnglish: 'Al-Masad', nameTranslation: 'The Palm Fiber', ayahCount: 5, revelationType: 'Meccan'),
  SurahInfo(number: 112, nameArabic: 'الإخلاص', nameEnglish: 'Al-Ikhlas', nameTranslation: 'The Sincerity', ayahCount: 4, revelationType: 'Meccan'),
  SurahInfo(number: 113, nameArabic: 'الفلق', nameEnglish: 'Al-Falaq', nameTranslation: 'The Daybreak', ayahCount: 5, revelationType: 'Meccan'),
  SurahInfo(number: 114, nameArabic: 'الناس', nameEnglish: 'An-Nas', nameTranslation: 'Mankind', ayahCount: 6, revelationType: 'Meccan'),
];

SurahInfo surahByNumber(int n) => kSurahs[n - 1];

// ---------------------------------------------------------------------------
// Juz (Parah) data + helpers for the Sabak/Sabqi/Manzil hifz workflow.
// ---------------------------------------------------------------------------

/// Start of each of the 30 Juz as [surahNumber, ayahNumber]; index 0 = Juz 1.
const List<List<int>> kJuzStarts = [
  [1, 1], [2, 142], [2, 253], [3, 93], [4, 24],
  [4, 148], [5, 82], [6, 111], [7, 88], [8, 41],
  [9, 93], [11, 6], [12, 53], [15, 1], [17, 1],
  [18, 75], [21, 1], [23, 1], [25, 21], [27, 56],
  [29, 46], [33, 31], [36, 28], [39, 32], [41, 47],
  [46, 1], [51, 31], [58, 1], [67, 1], [78, 1],
];

/// Arabic-ish display names for the 30 Juz (by their opening word/surah).
const List<String> kJuzNames = [
  'Alif Lam Meem', 'Sayaqul', 'Tilkal Rusul', 'Lan Tanalu', 'Wal Muhsanat',
  'La Yuhibbullah', 'Wa Iza Sami\'u', 'Wa Lau Annana', 'Qalal Mala', 'Wa\'lamu',
  'Ya\'tazerun', 'Wa Mamin Dabbah', 'Wa Ma Ubrioo', 'Rubama', 'Subhanalladhi',
  'Qal Alam', 'Aqtaraba', 'Qad Aflaha', 'Wa Qalalladhina', 'A\'man Khalaq',
  'Utlu Ma Oohiya', 'Wa Manyaqnut', 'Wa Mali', 'Faman Azlam', 'Ilaihi Yuraddu',
  'Ha\'a Meem', 'Qala Fama Khatbukum', 'Qad Sami Allah', 'Tabarakalladhi', 'Amma',
];

int _cumulativeAyahsBefore(int surah) {
  int sum = 0;
  for (int s = 1; s < surah; s++) {
    sum += kSurahs[s - 1].ayahCount;
  }
  return sum;
}

/// 1-based global ayah index (1..6236).
int globalAyahNumber(int surah, int ayah) =>
    _cumulativeAyahsBefore(surah) + ayah;

int juzStartGlobal(int juz) =>
    globalAyahNumber(kJuzStarts[juz - 1][0], kJuzStarts[juz - 1][1]);

/// Which Juz (1..30) a given ayah belongs to.
int juzOfAyah(int surah, int ayah) {
  final g = globalAyahNumber(surah, ayah);
  for (int j = 30; j >= 1; j--) {
    if (g >= juzStartGlobal(j)) return j;
  }
  return 1;
}

int _juzOfGlobal(int g) {
  for (int j = 30; j >= 1; j--) {
    if (g >= juzStartGlobal(j)) return j;
  }
  return 1;
}

/// Number of ayahs in a Juz.
int ayahsInJuz(int juz) {
  final start = juzStartGlobal(juz);
  final end = juz < 30 ? juzStartGlobal(juz + 1) : kTotalAyahs + 1;
  return end - start;
}

/// Rough estimate of Mushaf lines for an ayah range. Uses ~300 lines per Juz
/// (≈20 pages × 15 lines) distributed across that Juz's ayahs, so the figure
/// reflects that later Juz have shorter ayahs (more ayahs per line).
int estimateLines(int fromSurah, int fromAyah, int toSurah, int toAyah) {
  final g1 = globalAyahNumber(fromSurah, fromAyah);
  final g2 = globalAyahNumber(toSurah, toAyah);
  if (g2 < g1) return 0;
  double lines = 0;
  for (int g = g1; g <= g2; g++) {
    final juz = _juzOfGlobal(g);
    final perAyah = 300.0 / ayahsInJuz(juz);
    lines += perAyah;
  }
  return lines.round().clamp(1, 100000);
}
