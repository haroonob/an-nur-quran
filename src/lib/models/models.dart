import 'package:flutter/material.dart' show Color;
import 'package:intl/intl.dart';
import '../data/quran_data.dart';

String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Memorization status of a single surah.
enum HifzStatus { notStarted, inProgress, memorized }

/// Per-surah progress. memorizedAyahs = how many ayahs (1..ayahCount) the user
/// has memorized, counted from the start of the surah.
class SurahProgress {
  final int surah;
  int memorizedAyahs;
  HifzStatus status;
  DateTime? lastReviewed;
  int strength; // 0..5 spaced-repetition strength box

  SurahProgress({
    required this.surah,
    this.memorizedAyahs = 0,
    this.status = HifzStatus.notStarted,
    this.lastReviewed,
    this.strength = 0,
  });

  Map<String, dynamic> toJson() => {
        'surah': surah,
        'memorizedAyahs': memorizedAyahs,
        'status': status.index,
        'lastReviewed': lastReviewed?.toIso8601String(),
        'strength': strength,
      };

  factory SurahProgress.fromJson(Map<String, dynamic> j) => SurahProgress(
        surah: j['surah'] as int,
        memorizedAyahs: j['memorizedAyahs'] as int? ?? 0,
        status: HifzStatus.values[j['status'] as int? ?? 0],
        lastReviewed: j['lastReviewed'] != null
            ? DateTime.tryParse(j['lastReviewed'] as String)
            : null,
        strength: j['strength'] as int? ?? 0,
      );
}

/// A contiguous (possibly cross-surah) range of ayahs.
class Portion {
  final int fromSurah;
  final int fromAyah;
  final int toSurah;
  final int toAyah;
  const Portion(this.fromSurah, this.fromAyah, this.toSurah, this.toAyah);

  int get ayahCount =>
      globalAyahNumber(toSurah, toAyah) -
      globalAyahNumber(fromSurah, fromAyah) +
      1;

  int get lines => estimateLines(fromSurah, fromAyah, toSurah, toAyah);

  int get juz => juzOfAyah(fromSurah, fromAyah);

  /// Human label, e.g. "Al-Mulk 1–30" or "An-Naba 1–40, An-Naziʿat 1–46".
  String describe() {
    final parts = <String>[];
    for (int s = fromSurah; s <= toSurah; s++) {
      final start = s == fromSurah ? fromAyah : 1;
      final end = s == toSurah ? toAyah : surahByNumber(s).ayahCount;
      parts.add('${surahByNumber(s).nameEnglish} $start–$end');
    }
    return parts.join(', ');
  }

  Map<String, dynamic> toJson() => {
        'fromSurah': fromSurah,
        'fromAyah': fromAyah,
        'toSurah': toSurah,
        'toAyah': toAyah,
      };

  factory Portion.fromJson(Map<String, dynamic> j) => Portion(
        j['fromSurah'] as int,
        j['fromAyah'] as int,
        j['toSurah'] as int,
        j['toAyah'] as int,
      );
}

/// A revision task category following the classic hifz routine.
/// Sabak = today's new lesson, Sabqi = recent (current Parah), Manzil = old.
enum RevisionType { sabaq, sabqi, manzil }

extension RevisionTypeX on RevisionType {
  String get label {
    switch (this) {
      case RevisionType.sabaq:
        return 'Sabaq (new)';
      case RevisionType.sabqi:
        return 'Sabqi (recent)';
      case RevisionType.manzil:
        return 'Manzil (old)';
    }
  }
}

/// A scheduled revision item.
class RevisionItem {
  final String id;
  final int surah;
  final int fromAyah;
  final int toAyah;
  RevisionType type;
  DateTime dueDate;
  int box; // Leitner box 0..5
  bool done;

  RevisionItem({
    required this.id,
    required this.surah,
    required this.fromAyah,
    required this.toAyah,
    required this.type,
    required this.dueDate,
    this.box = 0,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'surah': surah,
        'fromAyah': fromAyah,
        'toAyah': toAyah,
        'type': type.index,
        'dueDate': dueDate.toIso8601String(),
        'box': box,
        'done': done,
      };

  factory RevisionItem.fromJson(Map<String, dynamic> j) => RevisionItem(
        id: j['id'] as String,
        surah: j['surah'] as int,
        fromAyah: j['fromAyah'] as int,
        toAyah: j['toAyah'] as int,
        type: RevisionType.values[j['type'] as int? ?? 0],
        dueDate: DateTime.parse(j['dueDate'] as String),
        box: j['box'] as int? ?? 0,
        done: j['done'] as bool? ?? false,
      );
}

/// Daily activity log for streaks & stats.
class DailyLog {
  final String date; // yyyy-MM-dd
  int ayahsMemorized;
  int ayahsReviewed;
  int minutes;

  DailyLog({
    required this.date,
    this.ayahsMemorized = 0,
    this.ayahsReviewed = 0,
    this.minutes = 0,
  });

  bool get active => ayahsMemorized > 0 || ayahsReviewed > 0 || minutes > 0;

  Map<String, dynamic> toJson() => {
        'date': date,
        'ayahsMemorized': ayahsMemorized,
        'ayahsReviewed': ayahsReviewed,
        'minutes': minutes,
      };

  factory DailyLog.fromJson(Map<String, dynamic> j) => DailyLog(
        date: j['date'] as String,
        ayahsMemorized: j['ayahsMemorized'] as int? ?? 0,
        ayahsReviewed: j['ayahsReviewed'] as int? ?? 0,
        minutes: j['minutes'] as int? ?? 0,
      );
}

/// Recitation accuracy record for one ayah, accumulated across attempts.
/// Used to surface "weak ayahs" to review on the Stats screen.
class AyahScore {
  final int surah;
  final int ayah;
  int attempts;
  int lastCorrect;
  int total;
  DateTime lastAt;

  AyahScore({
    required this.surah,
    required this.ayah,
    this.attempts = 0,
    this.lastCorrect = 0,
    this.total = 0,
    required this.lastAt,
  });

  double get lastAccuracy => total == 0 ? 0 : lastCorrect / total;

  static String keyFor(int surah, int ayah) => '$surah:$ayah';
  String get key => keyFor(surah, ayah);

  Map<String, dynamic> toJson() => {
        'surah': surah,
        'ayah': ayah,
        'attempts': attempts,
        'lastCorrect': lastCorrect,
        'total': total,
        'lastAt': lastAt.toIso8601String(),
      };

  factory AyahScore.fromJson(Map<String, dynamic> j) => AyahScore(
        surah: j['surah'] as int,
        ayah: j['ayah'] as int,
        attempts: j['attempts'] as int? ?? 0,
        lastCorrect: j['lastCorrect'] as int? ?? 0,
        total: j['total'] as int? ?? 0,
        lastAt: DateTime.tryParse(j['lastAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// One recitation entry in the Diary (Sabak / Sabqi / Manzil / free practice).
class DiaryEntry {
  final String id;
  final String date; // yyyy-MM-dd
  final RevisionType type;
  final Portion portion;
  final int recited; // ayahs attempted
  final int total; // ayahs in portion
  final int mistakes; // listener-flagged or self-marked mistakes
  final bool withListener;
  final bool countsToday; // false for free practice
  final DateTime at;

  DiaryEntry({
    required this.id,
    required this.date,
    required this.type,
    required this.portion,
    required this.recited,
    required this.total,
    this.mistakes = 0,
    this.withListener = false,
    this.countsToday = true,
    required this.at,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'type': type.index,
        'portion': portion.toJson(),
        'recited': recited,
        'total': total,
        'mistakes': mistakes,
        'withListener': withListener,
        'countsToday': countsToday,
        'at': at.toIso8601String(),
      };

  factory DiaryEntry.fromJson(Map<String, dynamic> j) => DiaryEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        type: RevisionType.values[j['type'] as int? ?? 0],
        portion: Portion.fromJson(j['portion'] as Map<String, dynamic>),
        recited: j['recited'] as int? ?? 0,
        total: j['total'] as int? ?? 0,
        mistakes: j['mistakes'] as int? ?? 0,
        withListener: j['withListener'] as bool? ?? false,
        countsToday: j['countsToday'] as bool? ?? true,
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
      );
}

/// The user's ongoing hifz plan: today's Sabak, current Parah for Sabqi,
/// and the Manzil (old-revision) cycle configuration.
class HifzPlan {
  Portion? sabak; // the portion currently being memorised
  int currentJuz; // Sabqi: Parah being revised (1..30)
  int manzilCycleDays; // days to cover all memorised portions
  int manzilCursor; // rotation cursor over memorised ayahs
  bool revisionOnlyToday; // skip new Sabak today
  String? revisionOnlyDate; // date the above flag applies to

  HifzPlan({
    this.sabak,
    this.currentJuz = 30,
    this.manzilCycleDays = 10,
    this.manzilCursor = 0,
    this.revisionOnlyToday = false,
    this.revisionOnlyDate,
  });

  Map<String, dynamic> toJson() => {
        'sabak': sabak?.toJson(),
        'currentJuz': currentJuz,
        'manzilCycleDays': manzilCycleDays,
        'manzilCursor': manzilCursor,
        'revisionOnlyToday': revisionOnlyToday,
        'revisionOnlyDate': revisionOnlyDate,
      };

  factory HifzPlan.fromJson(Map<String, dynamic> j) => HifzPlan(
        sabak: j['sabak'] != null
            ? Portion.fromJson(j['sabak'] as Map<String, dynamic>)
            : null,
        currentJuz: j['currentJuz'] as int? ?? 30,
        manzilCycleDays: j['manzilCycleDays'] as int? ?? 10,
        manzilCursor: j['manzilCursor'] as int? ?? 0,
        revisionOnlyToday: j['revisionOnlyToday'] as bool? ?? false,
        revisionOnlyDate: j['revisionOnlyDate'] as String?,
      );
}

/// User settings & goals.
class AppSettings {
  int dailyAyahGoal;
  bool darkMode;
  bool reminderEnabled;
  int reminderHour;
  int reminderMinute;
  int reciterIndex;
  int scriptIndex; // 0 = Uthmani, 1 = Indo-Pak
  double arabicFontSize;
  int mushafLayoutIndex; // 0 = King Fahd 15-line, 1 = Taj Indo-Pak 16-line
  List<String> activeTranslations; // fawazahmed0 edition ids to show under ayahs
  int? activeTafsirId; // quran.com tafsir id for the tafsir viewer
  bool showTranslation; // show translation lines in the reader
  int readerTheme; // 0 auto, 1 light, 2 dark (sepia-dark), 3 green
  bool scrollLayout; // Mushaf: false = Book (page), true = Scroll (continuous)
  int listenRepeat; // staged practice: number of "Listen" repeats
  double playbackSpeed; // audio playback speed (0.5–2.0)
  int lastReadSurah; // "continue from last time" position
  int lastReadAyah;
  bool useQuranAsr; // beta: on-device Quran-specific recognition engine

  AppSettings({
    this.dailyAyahGoal = 5,
    this.darkMode = false,
    this.reminderEnabled = false,
    this.reminderHour = 6,
    this.reminderMinute = 0,
    this.reciterIndex = 0,
    this.scriptIndex = 0,
    this.arabicFontSize = 30,
    this.mushafLayoutIndex = 0,
    List<String>? activeTranslations,
    this.activeTafsirId,
    this.showTranslation = true,
    this.readerTheme = 0,
    this.scrollLayout = false,
    this.listenRepeat = 3,
    this.playbackSpeed = 1.0,
    this.lastReadSurah = 0,
    this.lastReadAyah = 0,
    this.useQuranAsr = false,
  }) : activeTranslations = activeTranslations ?? <String>[];

  Map<String, dynamic> toJson() => {
        'dailyAyahGoal': dailyAyahGoal,
        'darkMode': darkMode,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'reciterIndex': reciterIndex,
        'scriptIndex': scriptIndex,
        'arabicFontSize': arabicFontSize,
        'mushafLayoutIndex': mushafLayoutIndex,
        'activeTranslations': activeTranslations,
        'activeTafsirId': activeTafsirId,
        'showTranslation': showTranslation,
        'readerTheme': readerTheme,
        'scrollLayout': scrollLayout,
        'listenRepeat': listenRepeat,
        'playbackSpeed': playbackSpeed,
        'lastReadSurah': lastReadSurah,
        'lastReadAyah': lastReadAyah,
        'useQuranAsr': useQuranAsr,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        dailyAyahGoal: j['dailyAyahGoal'] as int? ?? 5,
        darkMode: j['darkMode'] as bool? ?? false,
        reminderEnabled: j['reminderEnabled'] as bool? ?? false,
        reminderHour: j['reminderHour'] as int? ?? 6,
        reminderMinute: j['reminderMinute'] as int? ?? 0,
        reciterIndex: j['reciterIndex'] as int? ?? 0,
        scriptIndex: j['scriptIndex'] as int? ?? 0,
        arabicFontSize: (j['arabicFontSize'] as num?)?.toDouble() ?? 30,
        mushafLayoutIndex: j['mushafLayoutIndex'] as int? ?? 0,
        activeTranslations:
            (j['activeTranslations'] as List?)?.cast<String>().toList(),
        activeTafsirId: j['activeTafsirId'] as int?,
        showTranslation: j['showTranslation'] as bool? ?? true,
        readerTheme: j['readerTheme'] as int? ?? 0,
        scrollLayout: j['scrollLayout'] as bool? ?? false,
        listenRepeat: j['listenRepeat'] as int? ?? 3,
        playbackSpeed: (j['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
        lastReadSurah: j['lastReadSurah'] as int? ?? 0,
        lastReadAyah: j['lastReadAyah'] as int? ?? 0,
        useQuranAsr: j['useQuranAsr'] as bool? ?? false,
      );
}

/// A reader colour theme for the Mushaf page (background + ink).
class ReaderPalette {
  final Color bg;
  final Color ink;
  final Color faint; // baseline / dividers
  const ReaderPalette(this.bg, this.ink, this.faint);
}

/// A private note or bookmark anchored to an ayah.
class AyahNote {
  final int surah;
  final int ayah;
  String text;
  bool bookmarked;
  final DateTime updated;
  AyahNote({
    required this.surah,
    required this.ayah,
    this.text = '',
    this.bookmarked = false,
    required this.updated,
  });
  String get key => '$surah:$ayah';
  Map<String, dynamic> toJson() => {
        'surah': surah,
        'ayah': ayah,
        'text': text,
        'bookmarked': bookmarked,
        'updated': updated.toIso8601String(),
      };
  factory AyahNote.fromJson(Map<String, dynamic> j) => AyahNote(
        surah: j['surah'] as int,
        ayah: j['ayah'] as int,
        text: j['text'] as String? ?? '',
        bookmarked: j['bookmarked'] as bool? ?? false,
        updated:
            DateTime.tryParse(j['updated'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Lightweight gamification profile: experience points → level.
class GameProfile {
  int xp;
  GameProfile({this.xp = 0});

  /// Level grows with the square-root of XP so early levels come quickly and
  /// later ones take longer. Level 1 at 0 XP.
  int get level => (1 + (xp / 100).floor()).clamp(1, 999);
  int get xpIntoLevel => xp % 100;
  int get xpForNextLevel => 100;

  Map<String, dynamic> toJson() => {'xp': xp};
  factory GameProfile.fromJson(Map<String, dynamic> j) =>
      GameProfile(xp: j['xp'] as int? ?? 0);
}
