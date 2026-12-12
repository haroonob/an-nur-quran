import 'package:flutter/material.dart';
import '../data/quran_data.dart';
import '../data/storage.dart';
import '../models/models.dart';

/// Leitner-style intervals (in days) per box index for spaced revision.
const List<int> kBoxIntervals = [1, 2, 4, 7, 15, 30];

class AppState extends ChangeNotifier {
  final Storage storage;

  Map<int, SurahProgress> progress;
  List<RevisionItem> revisions;
  Map<String, DailyLog> logs;
  AppSettings settings;
  Map<String, AyahScore> scores;
  HifzPlan plan;
  List<DiaryEntry> diary;
  Map<String, AyahNote> notes;
  GameProfile game;

  AppState(this.storage)
      : progress = storage.loadProgress(),
        revisions = storage.loadRevisions(),
        logs = storage.loadLogs(),
        settings = storage.loadSettings(),
        scores = storage.loadScores(),
        plan = storage.loadPlan(),
        diary = storage.loadDiary(),
        notes = storage.loadNotes(),
        game = storage.loadGame();

  // ---- Notes & bookmarks ---------------------------------------------------

  AyahNote? noteFor(int surah, int ayah) => notes['$surah:$ayah'];
  bool isBookmarked(int surah, int ayah) =>
      notes['$surah:$ayah']?.bookmarked ?? false;

  List<AyahNote> get bookmarks =>
      notes.values.where((n) => n.bookmarked).toList()
        ..sort((a, b) => b.updated.compareTo(a.updated));
  List<AyahNote> get allNotes =>
      notes.values.where((n) => n.text.trim().isNotEmpty).toList()
        ..sort((a, b) => b.updated.compareTo(a.updated));

  void setNote(int surah, int ayah, String text) {
    final k = '$surah:$ayah';
    final existing = notes[k];
    notes[k] = AyahNote(
      surah: surah,
      ayah: ayah,
      text: text,
      bookmarked: existing?.bookmarked ?? false,
      updated: DateTime.now(),
    );
    storage.saveNotes(notes);
    notifyListeners();
  }

  void toggleBookmark(int surah, int ayah) {
    final k = '$surah:$ayah';
    final existing = notes[k];
    notes[k] = AyahNote(
      surah: surah,
      ayah: ayah,
      text: existing?.text ?? '',
      bookmarked: !(existing?.bookmarked ?? false),
      updated: DateTime.now(),
    );
    storage.saveNotes(notes);
    notifyListeners();
  }

  // ---- Gamification --------------------------------------------------------

  /// Award [amount] XP (and surface a level-up to listeners).
  void addXp(int amount) {
    if (amount <= 0) return;
    game.xp += amount;
    storage.saveGame(game);
    notifyListeners();
  }

  // ---- Derived values ------------------------------------------------------

  SurahProgress progressFor(int surah) =>
      progress[surah] ?? SurahProgress(surah: surah);

  int get totalMemorizedAyahs =>
      progress.values.fold(0, (s, p) => s + p.memorizedAyahs);

  double get completionPercent => totalMemorizedAyahs / kTotalAyahs;

  int get memorizedSurahCount => progress.values
      .where((p) => p.status == HifzStatus.memorized)
      .length;

  DailyLog todayLog() {
    final k = dateKey(DateTime.now());
    return logs[k] ??= DailyLog(date: k);
  }

  int get currentStreak {
    int streak = 0;
    DateTime day = DateTime.now();
    // Allow today to be incomplete without breaking an existing streak.
    if (!(logs[dateKey(day)]?.active ?? false)) {
      day = day.subtract(const Duration(days: 1));
    }
    while (logs[dateKey(day)]?.active ?? false) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get todayProgress =>
      todayLog().ayahsMemorized + todayLog().ayahsReviewed;

  bool get dailyGoalMet => todayProgress >= settings.dailyAyahGoal;

  List<RevisionItem> get dueRevisions {
    final now = DateTime.now();
    final items = revisions
        .where((r) => !r.done && !r.dueDate.isAfter(now))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return items;
  }

  // ---- Mutations -----------------------------------------------------------

  void setMemorizedAyahs(int surah, int ayahs) {
    final info = surahByNumber(surah);
    ayahs = ayahs.clamp(0, info.ayahCount);
    final p = progressFor(surah);
    final delta = ayahs - p.memorizedAyahs;
    p.memorizedAyahs = ayahs;
    p.status = ayahs == 0
        ? HifzStatus.notStarted
        : (ayahs >= info.ayahCount
            ? HifzStatus.memorized
            : HifzStatus.inProgress);
    p.lastReviewed = DateTime.now();
    progress[surah] = p;
    if (delta > 0) {
      todayLog().ayahsMemorized += delta;
    }
    _persistAll();
    notifyListeners();
  }

  void toggleSurahMemorized(int surah) {
    final info = surahByNumber(surah);
    final p = progressFor(surah);
    setMemorizedAyahs(
        surah, p.status == HifzStatus.memorized ? 0 : info.ayahCount);
  }

  /// Schedule a new revision item and immediately add it to the queue.
  void addRevision(int surah, int fromAyah, int toAyah, RevisionType type) {
    revisions.add(RevisionItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      surah: surah,
      fromAyah: fromAyah,
      toAyah: toAyah,
      type: type,
      dueDate: DateTime.now(),
    ));
    storage.saveRevisions(revisions);
    notifyListeners();
  }

  /// Mark a revision as reviewed. [good] promotes to the next Leitner box
  /// (longer interval); otherwise it resets to box 0 (review again tomorrow).
  void reviewRevision(RevisionItem item, {required bool good}) {
    item.box = good
        ? (item.box + 1).clamp(0, kBoxIntervals.length - 1)
        : 0;
    final interval = kBoxIntervals[item.box];
    item.dueDate = DateTime.now().add(Duration(days: interval));
    item.done = false;
    final count = item.toAyah - item.fromAyah + 1;
    todayLog().ayahsReviewed += count;
    final p = progressFor(item.surah);
    p.lastReviewed = DateTime.now();
    p.strength = item.box;
    progress[item.surah] = p;
    _persistAll();
    notifyListeners();
  }

  void removeRevision(RevisionItem item) {
    revisions.removeWhere((r) => r.id == item.id);
    storage.saveRevisions(revisions);
    notifyListeners();
  }

  void addMinutes(int minutes) {
    todayLog().minutes += minutes;
    storage.saveLogs(logs);
    notifyListeners();
  }

  /// Record a recitation attempt's accuracy for one ayah (from Hifz/Nazra).
  void recordRecitation(int surah, int ayah, int correct, int total) {
    if (total <= 0) return;
    final key = AyahScore.keyFor(surah, ayah);
    final s = scores[key] ??
        AyahScore(surah: surah, ayah: ayah, lastAt: DateTime.now());
    s.attempts += 1;
    s.lastCorrect = correct;
    s.total = total;
    s.lastAt = DateTime.now();
    scores[key] = s;
    storage.saveScores(scores);
    notifyListeners();
  }

  /// Ayahs recited with < 80% accuracy on the last attempt, weakest first.
  List<AyahScore> get weakAyahs {
    final list = scores.values.where((s) => s.lastAccuracy < 0.8).toList()
      ..sort((a, b) => a.lastAccuracy.compareTo(b.lastAccuracy));
    return list;
  }

  // ---- Sabak / Sabqi / Manzil plan ----------------------------------------

  void savePlan() {
    storage.savePlan(plan);
    notifyListeners();
  }

  /// True only when "revision only" was turned on for today's date.
  bool get isRevisionOnlyToday =>
      plan.revisionOnlyToday && plan.revisionOnlyDate == dateKey(DateTime.now());

  void setRevisionOnlyToday(bool v) {
    plan.revisionOnlyToday = v;
    plan.revisionOnlyDate = v ? dateKey(DateTime.now()) : null;
    savePlan();
  }

  void setSabak(Portion p) {
    plan.sabak = p;
    savePlan();
  }

  void clearSabak() {
    plan.sabak = null;
    savePlan();
  }

  void setCurrentJuz(int juz) {
    plan.currentJuz = juz.clamp(1, 30);
    savePlan();
  }

  void setManzilCycleDays(int days) {
    plan.manzilCycleDays = days.clamp(1, 60);
    savePlan();
  }

  /// Mark the current Sabak as memorised: commit it to progress, log it,
  /// and clear it from the plan so a new Sabak can be set.
  void declareSabakMemorised() {
    final p = plan.sabak;
    if (p == null) return;
    for (int s = p.fromSurah; s <= p.toSurah; s++) {
      final end = s == p.toSurah ? p.toAyah : surahByNumber(s).ayahCount;
      final cur = progressFor(s).memorizedAyahs;
      if (end > cur) setMemorizedAyahs(s, end); // also updates today log
    }
    diary.insert(
      0,
      DiaryEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: dateKey(DateTime.now()),
        type: RevisionType.sabaq,
        portion: p,
        recited: p.ayahCount,
        total: p.ayahCount,
        at: DateTime.now(),
      ),
    );
    storage.saveDiary(diary);
    plan.currentJuz = p.juz; // Sabqi follows the Parah you're memorising
    plan.sabak = null;
    savePlan();
    addXp(50 + p.ayahCount * 10); // memorising a Sabak is the biggest reward
  }

  /// The memorised slice inside the current Parah (for Sabqi), or null.
  Portion? get sabqiPortion {
    final juz = plan.currentJuz;
    final start = juzStartGlobal(juz);
    final end = juz < 30 ? juzStartGlobal(juz + 1) - 1 : kTotalAyahs;
    // Find memorised ayahs whose global index falls inside this Juz.
    int? first, last;
    for (final pr in progress.values) {
      if (pr.memorizedAyahs <= 0) continue;
      final gFrom = globalAyahNumber(pr.surah, 1);
      final gTo = globalAyahNumber(pr.surah, pr.memorizedAyahs);
      final lo = gFrom > start ? gFrom : start;
      final hi = gTo < end ? gTo : end;
      if (lo <= hi) {
        first = first == null ? lo : (lo < first ? lo : first);
        last = last == null ? hi : (hi > last ? hi : last);
      }
    }
    if (first == null || last == null) return null;
    final a = _fromGlobal(first);
    final b = _fromGlobal(last);
    return Portion(a[0], a[1], b[0], b[1]);
  }

  /// Flattened, globally-ordered list of memorised ayahs as [surah, ayah].
  List<List<int>> get _memorisedAyahs {
    final out = <List<int>>[];
    final surahs = progress.values.where((p) => p.memorizedAyahs > 0).toList()
      ..sort((a, b) => a.surah.compareTo(b.surah));
    for (final p in surahs) {
      for (int a = 1; a <= p.memorizedAyahs; a++) {
        out.add([p.surah, a]);
      }
    }
    return out;
  }

  /// Today's Manzil slice: 1/cycle of all memorised ayahs, rotating by day.
  Portion? get manzilPortionToday {
    final all = _memorisedAyahs;
    if (all.isEmpty) return null;
    final cycle = plan.manzilCycleDays.clamp(1, 60);
    final perDay = (all.length / cycle).ceil();
    // Rotate the slice by day so the whole corpus is covered over the cycle.
    final dayIndex =
        (DateTime.now().difference(DateTime(2026)).inDays) % cycle;
    final startIdx = (dayIndex * perDay).clamp(0, all.length - 1);
    final endIdx = (startIdx + perDay - 1).clamp(0, all.length - 1);
    final a = all[startIdx];
    final b = all[endIdx];
    return Portion(a[0], a[1], b[0], b[1]);
  }

  static List<int> _fromGlobal(int g) {
    for (int s = 1; s <= kTotalSurahs; s++) {
      final count = surahByNumber(s).ayahCount;
      if (g <= count) return [s, g];
      g -= count;
    }
    return [kTotalSurahs, surahByNumber(kTotalSurahs).ayahCount];
  }

  /// Log a recitation of [portion] in the diary and advance today's activity.
  void logRecitation({
    required RevisionType type,
    required Portion portion,
    required int recited,
    required int total,
    int mistakes = 0,
    bool withListener = false,
    bool countsToday = true,
  }) {
    diary.insert(
      0,
      DiaryEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: dateKey(DateTime.now()),
        type: type,
        portion: portion,
        recited: recited,
        total: total,
        mistakes: mistakes,
        withListener: withListener,
        countsToday: countsToday,
        at: DateTime.now(),
      ),
    );
    storage.saveDiary(diary);
    if (countsToday && recited > 0) {
      todayLog().ayahsReviewed += recited;
      storage.saveLogs(logs);
      addXp(recited * 5 + (withListener ? 10 : 0)); // reviewing earns XP
    }
    notifyListeners();
  }

  List<DiaryEntry> get diaryToday {
    final k = dateKey(DateTime.now());
    return diary.where((e) => e.date == k).toList();
  }

  void updateSettings(AppSettings s) {
    settings = s;
    storage.saveSettings(s);
    notifyListeners();
  }

  /// Remember where the reader was, for "Continue from last time".
  void setLastRead(int surah, int ayah) {
    settings.lastReadSurah = surah;
    settings.lastReadAyah = ayah;
    storage.saveSettings(settings);
    // No notifyListeners: avoids rebuilding the open reader on every scroll.
  }

  bool get hasLastRead => settings.lastReadSurah > 0;

  /// Last [days] days of logs, oldest first, filling gaps with empty logs.
  List<DailyLog> recentLogs(int days) {
    final out = <DailyLog>[];
    for (int i = days - 1; i >= 0; i--) {
      final d = dateKey(DateTime.now().subtract(Duration(days: i)));
      out.add(logs[d] ?? DailyLog(date: d));
    }
    return out;
  }

  void _persistAll() {
    storage.saveProgress(progress);
    storage.saveRevisions(revisions);
    storage.saveLogs(logs);
  }
}
