/// A small, offline rotation of well-known ayahs for the "Ayah of the day"
/// card, so the Home screen has something meaningful without a network call.
class DailyAyah {
  final int surah;
  final int ayah;
  final String arabic;
  final String translation;
  const DailyAyah(this.surah, this.ayah, this.arabic, this.translation);
}

const List<DailyAyah> kDailyAyahs = [
  DailyAyah(2, 286, 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      'Allah does not burden a soul beyond that it can bear.'),
  DailyAyah(94, 6, 'إِنَّ مَعَ الْعُسْرِ يُسْرًا',
      'Indeed, with hardship comes ease.'),
  DailyAyah(2, 152, 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
      'So remember Me; I will remember you. And be grateful to Me.'),
  DailyAyah(13, 28,
      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
      'Verily, in the remembrance of Allah do hearts find rest.'),
  DailyAyah(65, 3, 'وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ',
      'And whoever relies upon Allah — then He is sufficient for him.'),
  DailyAyah(39, 53,
      'لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ',
      'Do not despair of the mercy of Allah.'),
  DailyAyah(3, 139, 'وَلَا تَهِنُوا وَلَا تَحْزَنُوا وَأَنتُمُ الْأَعْلَوْنَ',
      'Do not lose heart nor grieve; you will be superior if you are believers.'),
  DailyAyah(2, 45, 'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ',
      'And seek help through patience and prayer.'),
  DailyAyah(40, 60, 'ادْعُونِي أَسْتَجِبْ لَكُمْ',
      'Call upon Me; I will respond to you.'),
  DailyAyah(55, 13, 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
      'So which of the favors of your Lord would you deny?'),
  DailyAyah(29, 69,
      'وَالَّذِينَ جَاهَدُوا فِينَا لَنَهْدِيَنَّهُمْ سُبُلَنَا',
      'And those who strive for Us — We will surely guide them to Our ways.'),
  DailyAyah(64, 11, 'وَمَن يُؤْمِن بِاللَّهِ يَهْدِ قَلْبَهُ',
      'And whoever believes in Allah — He will guide his heart.'),
];

DailyAyah ayahOfTheDay([DateTime? now]) {
  final d = now ?? DateTime.now();
  final dayOfYear =
      d.difference(DateTime(d.year, 1, 1)).inDays; // 0-based
  return kDailyAyahs[dayOfYear % kDailyAyahs.length];
}
