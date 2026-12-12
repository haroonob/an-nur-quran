import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' as intl;

import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../models/models.dart';
import 'portion_picker_screen.dart';
import 'recite_launcher.dart';
import 'free_practice_screen.dart';
import 'diary_screen.dart';
import 'dashboard_screen.dart';
import 'stats_screen.dart';
import 'bookmarks_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';
import '../data/ayah_of_the_day.dart';
import '../widgets/responsive.dart';

/// The daily hifz plan — Sabak (new), Sabqi (current Parah) and Manzil (old
/// revision) — each with a voice "listener" recite and mark-recited actions.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final revisionOnly = state.isRevisionOnlyToday;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Free practice',
            icon: const Icon(Icons.fitness_center),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const FreePracticeScreen())),
          ),
          IconButton(
            tooltip: 'Diary',
            icon: const Icon(Icons.menu_book),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DiaryScreen())),
          ),
        ],
      ),
      body: ContentWidth(
        maxWidth: 760,
        child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          _header(context, state),
          const SizedBox(height: 8),
          _ayahOfDay(context),
          _activityCard(context, state),
          _challengeCard(context, state),
          if (!revisionOnly) _sabakCard(context, state),
          if (revisionOnly)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No Sabak today — revision only.',
                  style: TextStyle(fontStyle: FontStyle.italic)),
            ),
          _sabqiCard(context, state),
          _manzilCard(context, state),
          SwitchListTile(
            title: const Text('Revision only today'),
            subtitle: Text(revisionOnly ? 'No Sabak today' : 'Sabak + revision'),
            value: revisionOnly,
            onChanged: (v) => state.setRevisionOnlyToday(v),
          ),
          _statsPeek(context, state),
          _bookmarksCard(context, state),
          _remindersCard(context, state),
          _communityCard(context),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              '"Recited" means each ayah was attempted with the listener, or you '
              'marked it. The listener can be wrong; it never decides what you '
              'have memorised — you do, with "Declare memorised".',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _header(BuildContext context, AppState state) {
    return Row(
      children: [
        Expanded(
          child: Text(
            intl.DateFormat('d MMM yyyy').format(DateTime.now()),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Chip(
          avatar: const Icon(Icons.local_fire_department,
              color: Colors.orange, size: 18),
          label: Text('${state.currentStreak} day streak'),
        ),
        const SizedBox(width: 6),
        Tooltip(
          message:
              'Level ${state.game.level} · ${state.game.xpIntoLevel}/${state.game.xpForNextLevel} XP to next',
          child: Chip(
            avatar: const Icon(Icons.military_tech,
                color: Colors.amber, size: 18),
            label: Text('Lv ${state.game.level}'),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Classic dashboard',
          icon: const Icon(Icons.dashboard_outlined),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DashboardScreen())),
        ),
      ],
    );
  }

  // ---- Home cards ---------------------------------------------------------

  Widget _ayahOfDay(BuildContext context) {
    final d = ayahOfTheDay();
    final info = surahByNumber(d.surah);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_sunny_outlined,
                    size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 6),
                const Text('Ayah of the day',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),
            Text(d.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 24, height: 1.9)),
            const SizedBox(height: 8),
            Text(d.translation,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ReaderScreen(
                          surah: d.surah, initialAyah: d.ayah)),
                ),
                child: Text('${info.nameEnglish} · ${d.surah}:${d.ayah}  →'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activityCard(BuildContext context, AppState state) {
    final today = state.todayProgress;
    final goal = state.settings.dailyAyahGoal;
    final due = state.dueRevisions.length;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Today's activity",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _activityStat('$today/$goal', 'ayahs today', Icons.menu_book),
                _activityStat('$due', 'revisions due', Icons.repeat),
                _activityStat('${state.currentStreak}', 'day streak',
                    Icons.local_fire_department),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: goal == 0 ? 0 : (today / goal).clamp(0, 1),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activityStat(String value, String label, IconData icon) => Column(
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      );

  Widget _challengeCard(BuildContext context, AppState state) {
    // A simple local weekly challenge: memorise 10 new ayahs this week.
    const target = 10;
    final done =
        state.recentLogs(7).fold<int>(0, (s, l) => s + l.ayahsMemorized);
    final pct = (done / target).clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Weekly challenge',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                Text('$done / $target'),
              ],
            ),
            const SizedBox(height: 6),
            const Text('Memorise 10 new ayahs this week'),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: pct, minHeight: 8),
            ),
            if (done >= target)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('✓ Challenge complete — baarakAllah!'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bookmarksCard(BuildContext context, AppState state) {
    final marks = state.bookmarks;
    if (marks.isEmpty) return const SizedBox.shrink();
    final show = marks.take(3).toList();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.bookmark),
            title: const Text('Bookmarks'),
            trailing: TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BookmarksScreen())),
              child: const Text('See all'),
            ),
          ),
          for (final b in show)
            ListTile(
              dense: true,
              leading: const Icon(Icons.chevron_right),
              title: Text(
                  '${surahByNumber(b.surah).nameEnglish} · ${b.surah}:${b.ayah}'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        ReaderScreen(surah: b.surah, initialAyah: b.ayah)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _remindersCard(BuildContext context, AppState state) {
    final s = state.settings;
    final time =
        '${s.reminderHour.toString().padLeft(2, '0')}:${s.reminderMinute.toString().padLeft(2, '0')}';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.notifications_outlined),
        title: const Text('Daily reminder'),
        subtitle: Text(s.reminderEnabled
            ? 'On · every day at $time'
            : 'Off — tap to set a daily hifz reminder'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SettingsScreen())),
      ),
    );
  }

  Widget _communityCard(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Opacity(
        opacity: 0.7,
        child: ListTile(
          leading: const Icon(Icons.groups_outlined),
          title: const Text('Group activities & challenges'),
          subtitle: const Text(
              'Coming soon — this needs an online account. An-Nur Quran is '
              'on-device & account-free today.'),
          trailing: const Chip(label: Text('Soon')),
        ),
      ),
    );
  }

  // ---- Stats peek ---------------------------------------------------------

  Widget _statsPeek(BuildContext context, AppState state) {
    final pct = (state.completionPercent * 100).toStringAsFixed(1);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.insights),
        title: const Text('Your progress'),
        subtitle: Text(
            '$pct% of the Quran · ${state.memorizedSurahCount} surahs · '
            '${state.currentStreak} day streak'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const StatsScreen())),
      ),
    );
  }

  // ---- Sabak --------------------------------------------------------------

  Widget _sabakCard(BuildContext context, AppState state) {
    final sabak = state.plan.sabak;
    return _PlanCard(
      title: 'Sabak',
      tag: 'MEMORISING NOW',
      accent: Colors.green,
      child: sabak == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('No Sabak set for today.'),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Set today\'s Sabak'),
                  onPressed: () => _pickSabak(context, state),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _portionLine(context, sabak),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.visibility_off, size: 18),
                      label: const Text('Memorize (hide & recite)'),
                      onPressed: () => openMushafHifz(context, sabak.fromSurah,
                          title: 'Sabak · ${sabak.describe()}'),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.volume_up, size: 18),
                      label: const Text('Listen'),
                      onPressed: () => recitePortion(context, sabak,
                          title: 'Sabak · ${sabak.describe()}', listen: true),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.repeat, size: 18),
                      label: const Text('Repeat audio'),
                      onPressed: () => recitePortion(context, sabak,
                          title: 'Sabak · ${sabak.describe()}', repeat: true),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.mic, size: 18),
                      label: const Text('Voice check'),
                      onPressed: () => recitePortion(context, sabak,
                          title: 'Sabak · ${sabak.describe()}'),
                    ),
                    TextButton(
                      onPressed: () => _markRecited(
                          context, state, RevisionType.sabaq, sabak),
                      child: const Text('Mark recited'),
                    ),
                  ],
                ),
                TextButton.icon(
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Declare memorised'),
                  onPressed: () => _declareMemorised(context, state),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Change portion'),
                  onPressed: () => _pickSabak(context, state, initial: sabak),
                ),
              ],
            ),
    );
  }

  Future<void> _pickSabak(BuildContext context, AppState state,
      {Portion? initial}) async {
    final portion = await Navigator.push<Portion>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PortionPickerScreen(title: 'Set Sabak', initial: initial),
      ),
    );
    if (portion != null) state.setSabak(portion);
  }

  Future<void> _declareMemorised(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Declare memorised?'),
        content: Text(
            'This marks "${state.plan.sabak?.describe()}" as memorised and '
            'moves it into your revision cycle.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Declare')),
        ],
      ),
    );
    if (ok == true) {
      state.declareSabakMemorised();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Added to revision — baarakAllah!')));
      }
    }
  }

  // ---- Sabqi --------------------------------------------------------------

  Widget _sabqiCard(BuildContext context, AppState state) {
    final juz = state.plan.currentJuz;
    final portion = state.sabqiPortion;
    return _PlanCard(
      title: 'Sabqi',
      tag: 'CURRENT PARAH',
      accent: Colors.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (portion == null)
            Text('Juz $juz (${kJuzNames[juz - 1]}): '
                'nothing memorised in this Parah yet.')
          else ...[
            _portionLine(context, portion),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.visibility_off, size: 18),
                  label: const Text('Memorize'),
                  onPressed: () => openMushafHifz(context, portion.fromSurah,
                      title: 'Sabqi · ${portion.describe()}'),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.volume_up, size: 18),
                  label: const Text('Listen'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Sabqi · ${portion.describe()}', listen: true),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.repeat, size: 18),
                  label: const Text('Repeat audio'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Sabqi · ${portion.describe()}', repeat: true),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.mic, size: 18),
                  label: const Text('Voice check'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Sabqi · ${portion.describe()}'),
                ),
                TextButton(
                  onPressed: () => _markRecited(
                      context, state, RevisionType.sabqi, portion),
                  child: const Text('Mark recited'),
                ),
              ],
            ),
          ],
          TextButton.icon(
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Change Parah'),
            onPressed: () => _changeParah(context, state),
          ),
        ],
      ),
    );
  }

  Future<void> _changeParah(BuildContext context, AppState state) async {
    final juz = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (_) => ListView(
        children: [
          for (int j = 1; j <= 30; j++)
            ListTile(
              dense: true,
              leading: CircleAvatar(radius: 14, child: Text('$j')),
              title: Text('Juz $j'),
              subtitle: Text(kJuzNames[j - 1]),
              selected: j == state.plan.currentJuz,
              onTap: () => Navigator.pop(context, j),
            ),
        ],
      ),
    );
    if (juz != null) state.setCurrentJuz(juz);
  }

  // ---- Manzil -------------------------------------------------------------

  Widget _manzilCard(BuildContext context, AppState state) {
    final portion = state.manzilPortionToday;
    return _PlanCard(
      title: 'Manzil',
      tag: 'OLDER REVISION',
      accent: Colors.deepPurple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (portion == null)
            const Text('Nothing memorised yet — your Manzil will grow here.')
          else ...[
            _portionLine(context, portion),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.visibility_off, size: 18),
                  label: const Text('Memorize'),
                  onPressed: () => openMushafHifz(context, portion.fromSurah,
                      title: 'Manzil · ${portion.describe()}'),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.volume_up, size: 18),
                  label: const Text('Listen'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Manzil · ${portion.describe()}', listen: true),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.repeat, size: 18),
                  label: const Text('Repeat audio'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Manzil · ${portion.describe()}', repeat: true),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.mic, size: 18),
                  label: const Text('Voice check'),
                  onPressed: () => recitePortion(context, portion,
                      title: 'Manzil · ${portion.describe()}'),
                ),
                TextButton(
                  onPressed: () => _markRecited(
                      context, state, RevisionType.manzil, portion),
                  child: const Text('Mark recited'),
                ),
              ],
            ),
            Text('Whole Manzil cycle: about ${state.plan.manzilCycleDays} days',
                style: Theme.of(context).textTheme.bodySmall),
          ],
          TextButton.icon(
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Cycle length'),
            onPressed: () => _changeCycle(context, state),
          ),
        ],
      ),
    );
  }

  Future<void> _changeCycle(BuildContext context, AppState state) async {
    final days = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (_) => ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Cover all memorised portions over…'),
          ),
          for (final d in [5, 7, 10, 14, 21, 30])
            ListTile(
              title: Text('$d days'),
              selected: d == state.plan.manzilCycleDays,
              onTap: () => Navigator.pop(context, d),
            ),
        ],
      ),
    );
    if (days != null) state.setManzilCycleDays(days);
  }

  // ---- shared -------------------------------------------------------------

  Widget _portionLine(BuildContext context, Portion p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.describe(),
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text('${p.ayahCount} ayahs · about ${p.lines} lines',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  void _markRecited(BuildContext context, AppState state, RevisionType type,
      Portion portion) {
    state.logRecitation(
      type: type,
      portion: portion,
      recited: portion.ayahCount,
      total: portion.ayahCount,
    );
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marked recited — added to your diary.')));
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String tag;
  final Color accent;
  final Widget child;
  const _PlanCard({
    required this.title,
    required this.tag,
    required this.accent,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            Text(tag,
                style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w600,
                    color: accent)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
