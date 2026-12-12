import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

/// Simple JSON-backed local persistence via SharedPreferences.
/// Everything is stored on-device; no accounts, no network needed.
class Storage {
  static const _kProgress = 'progress_v1';
  static const _kRevisions = 'revisions_v1';
  static const _kLogs = 'logs_v1';
  static const _kSettings = 'settings_v1';
  static const _kScores = 'ayah_scores_v1';
  static const _kPlan = 'hifz_plan_v1';
  static const _kDiary = 'diary_v1';
  static const _kNotes = 'ayah_notes_v1';
  static const _kGame = 'game_profile_v1';

  final SharedPreferences prefs;
  Storage(this.prefs);

  static Future<Storage> create() async {
    final p = await SharedPreferences.getInstance();
    return Storage(p);
  }

  // Progress -----------------------------------------------------------------
  Map<int, SurahProgress> loadProgress() {
    final raw = prefs.getString(_kProgress);
    if (raw == null) return {};
    final list = (jsonDecode(raw) as List)
        .map((e) => SurahProgress.fromJson(e as Map<String, dynamic>));
    return {for (final p in list) p.surah: p};
  }

  Future<void> saveProgress(Map<int, SurahProgress> map) =>
      prefs.setString(_kProgress,
          jsonEncode(map.values.map((e) => e.toJson()).toList()));

  // Revisions ----------------------------------------------------------------
  List<RevisionItem> loadRevisions() {
    final raw = prefs.getString(_kRevisions);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => RevisionItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRevisions(List<RevisionItem> items) => prefs.setString(
      _kRevisions, jsonEncode(items.map((e) => e.toJson()).toList()));

  // Logs ---------------------------------------------------------------------
  Map<String, DailyLog> loadLogs() {
    final raw = prefs.getString(_kLogs);
    if (raw == null) return {};
    final list = (jsonDecode(raw) as List)
        .map((e) => DailyLog.fromJson(e as Map<String, dynamic>));
    return {for (final l in list) l.date: l};
  }

  Future<void> saveLogs(Map<String, DailyLog> map) => prefs.setString(
      _kLogs, jsonEncode(map.values.map((e) => e.toJson()).toList()));

  // Settings -----------------------------------------------------------------
  AppSettings loadSettings() {
    final raw = prefs.getString(_kSettings);
    if (raw == null) return AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings s) =>
      prefs.setString(_kSettings, jsonEncode(s.toJson()));

  // Ayah scores (recitation accuracy) ---------------------------------------
  Map<String, AyahScore> loadScores() {
    final raw = prefs.getString(_kScores);
    if (raw == null) return {};
    final list = (jsonDecode(raw) as List)
        .map((e) => AyahScore.fromJson(e as Map<String, dynamic>));
    return {for (final s in list) s.key: s};
  }

  Future<void> saveScores(Map<String, AyahScore> map) => prefs.setString(
      _kScores, jsonEncode(map.values.map((e) => e.toJson()).toList()));

  // Hifz plan (Sabak/Sabqi/Manzil) ------------------------------------------
  HifzPlan loadPlan() {
    final raw = prefs.getString(_kPlan);
    if (raw == null) return HifzPlan();
    return HifzPlan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> savePlan(HifzPlan p) =>
      prefs.setString(_kPlan, jsonEncode(p.toJson()));

  // Diary --------------------------------------------------------------------
  List<DiaryEntry> loadDiary() {
    final raw = prefs.getString(_kDiary);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveDiary(List<DiaryEntry> items) => prefs.setString(
      _kDiary, jsonEncode(items.map((e) => e.toJson()).toList()));

  // Notes & bookmarks --------------------------------------------------------
  Map<String, AyahNote> loadNotes() {
    final raw = prefs.getString(_kNotes);
    if (raw == null) return {};
    final list = (jsonDecode(raw) as List)
        .map((e) => AyahNote.fromJson(e as Map<String, dynamic>));
    return {for (final n in list) n.key: n};
  }

  Future<void> saveNotes(Map<String, AyahNote> map) => prefs.setString(
      _kNotes, jsonEncode(map.values.map((e) => e.toJson()).toList()));

  // Gamification profile -----------------------------------------------------
  GameProfile loadGame() {
    final raw = prefs.getString(_kGame);
    if (raw == null) return GameProfile();
    return GameProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveGame(GameProfile g) =>
      prefs.setString(_kGame, jsonEncode(g.toJson()));
}
