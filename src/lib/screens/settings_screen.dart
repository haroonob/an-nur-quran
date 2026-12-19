import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import '../services/font_service.dart';
import '../services/taj_mushaf_service.dart';
import '../services/quran_api.dart';
import '../services/quran_asr_service.dart';
import '../services/notification_service.dart';
import 'content_library_screen.dart';
import 'bookmarks_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<QuranScript, double?> _downloadProgress = {};
  double? _tajProgress;
  double? _quranModelProgress;
  bool _quranModelReady = false;

  @override
  void initState() {
    super.initState();
    QuranModelService.instance
        .isDownloaded()
        .then((v) => mounted ? setState(() => _quranModelReady = v) : null);
  }

  Future<void> _downloadQuranModel() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _quranModelProgress = 0);
    try {
      await QuranModelService.instance.download(
        onProgress: (v) =>
            mounted ? setState(() => _quranModelProgress = v) : null,
      );
      if (mounted) {
        setState(() {
          _quranModelProgress = null;
          _quranModelReady = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _quranModelProgress = null);
      messenger.showSnackBar(
          SnackBar(content: Text('Model download failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _Header('Mushaf script & font'),
          ...kScripts.map((spec) => _scriptTile(state, spec)),

          const _Header('Mushaf page layout'),
          RadioListTile<int>(
            value: 0,
            groupValue: s.mushafLayoutIndex,
            title: const Text('King Fahd 15-line (Madinah)'),
            subtitle: const Text('Uthmani · per-page glyph fonts, on demand'),
            onChanged: (v) =>
                state.updateSettings(s..mushafLayoutIndex = v!),
          ),
          _tajLayoutTile(state),

          const _Header('Arabic text size'),
          Slider(
            min: 20,
            max: 48,
            divisions: 14,
            value: s.arabicFontSize,
            label: s.arabicFontSize.round().toString(),
            onChanged: (v) =>
                state.updateSettings(s..arabicFontSize = v),
          ),

          const _Header('Reciter (audio)'),
          for (int i = 0; i < kReciters.length; i++)
            RadioListTile<int>(
              value: i,
              groupValue: s.reciterIndex,
              title: Text(kReciters[i].name),
              onChanged: (v) => state.updateSettings(s..reciterIndex = v!),
            ),

          const _Header('Translations & Tafsir'),
          ListTile(
            leading: const Icon(Icons.translate),
            title: const Text('Translations & Tafsir'),
            subtitle: const Text('Download languages · choose tafsir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const ContentLibraryScreen()),
            ),
          ),
          SwitchListTile(
            title: const Text('Show translation in reader'),
            value: s.showTranslation,
            onChanged: (v) => state.updateSettings(s..showTranslation = v),
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_outline),
            title: const Text('Bookmarks & notes'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BookmarksScreen()),
            ),
          ),

          const _Header('Daily goal'),
          ListTile(
            title: const Text('Ayahs per day'),
            trailing: DropdownButton<int>(
              value: s.dailyAyahGoal,
              items: const [1, 3, 5, 10, 15, 20, 30]
                  .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                  .toList(),
              onChanged: (v) => state.updateSettings(s..dailyAyahGoal = v!),
            ),
          ),

          const _Header('Reminder'),
          SwitchListTile(
            title: const Text('Daily revision reminder'),
            value: s.reminderEnabled,
            onChanged: (v) => _toggleReminder(state, v),
          ),
          if (s.reminderEnabled)
            ListTile(
              title: const Text('Reminder time'),
              trailing: Text(
                  '${s.reminderHour.toString().padLeft(2, '0')}:${s.reminderMinute.toString().padLeft(2, '0')}'),
              onTap: () => _pickTime(state),
            ),

          const _Header('Appearance'),
          SwitchListTile(
            title: const Text('Dark mode'),
            value: s.darkMode,
            onChanged: (v) => state.updateSettings(s..darkMode = v),
          ),

          const _Header('Recitation & audio'),
          ListTile(
            title: const Text('Playback speed'),
            subtitle: Text('${s.playbackSpeed.toStringAsFixed(2)}×'),
            trailing: DropdownButton<double>(
              value: s.playbackSpeed,
              items: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                  .map((v) => DropdownMenuItem(
                      value: v, child: Text('${v}×')))
                  .toList(),
              onChanged: (v) =>
                  state.updateSettings(s..playbackSpeed = v ?? 1.0),
            ),
          ),
          ListTile(
            title: const Text('Listen repeats'),
            subtitle: const Text('Times each portion is played in staged practice'),
            trailing: DropdownButton<int>(
              value: s.listenRepeat,
              items: const [1, 2, 3, 5]
                  .map((v) => DropdownMenuItem(value: v, child: Text('×$v')))
                  .toList(),
              onChanged: (v) =>
                  state.updateSettings(s..listenRepeat = v ?? 3),
            ),
          ),

          const _Header('Recitation recognition (beta)'),
          SwitchListTile(
            title: const Text('Quran recognition engine'),
            subtitle: Text(_quranModelReady
                ? 'On-device Quran-tuned speech model (open-source, Apache-2.0). '
                    'Much more accurate for recitation than the phone\'s '
                    'recogniser. Works offline.'
                : 'Download the ${QuranModelService.approxSize} model below, '
                    'then turn this on. Wi-Fi recommended.'),
            value: s.useQuranAsr && _quranModelReady,
            onChanged: _quranModelReady
                ? (v) => state.updateSettings(s..useQuranAsr = v)
                : null,
          ),
          if (_quranModelProgress != null)
            ListTile(
              title: const Text('Downloading Quran model…'),
              subtitle: LinearProgressIndicator(
                  value: _quranModelProgress == 0 ? null : _quranModelProgress),
            )
          else if (!_quranModelReady)
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text(
                  'Download Quran model (${QuranModelService.approxSize})'),
              subtitle: const Text('One-time, cached on device · Wi-Fi recommended'),
              onTap: _downloadQuranModel,
            )
          else
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Quran model installed'),
              trailing: TextButton(
                onPressed: () async {
                  await QuranModelService.instance.delete();
                  state.updateSettings(s..useQuranAsr = false);
                  if (mounted) setState(() => _quranModelReady = false);
                },
                child: const Text('Remove'),
              ),
            ),

          const _Header('About'),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Powered by Codenexr'),
            subtitle: const Text('codenexr.com'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _openUrl('https://codenexr.com/'),
          ),

          const _Header('Resources & credits'),
          _resourceTile('Quran text & audio', 'alquran.cloud',
              'https://alquran.cloud'),
          _resourceTile('Quran text, QCF fonts & King Fahd layout',
              'quran.com', 'https://quran.com'),
          _resourceTile('Taj 16-line layout & Indo-Pak script',
              'Quranic Universal Library (QUL)',
              'https://github.com/haroonob/hifzapp-assets'),
          _resourceTile('Open-source project', 'github.com/haroonob/hifzapp-assets',
              'https://github.com/haroonob/hifzapp-assets'),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'May Allah accept the effort of everyone who made these resources freely available.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),

          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'All progress is stored only on this device. '
              'Quran text and audio are fetched from public APIs; '
              'Mushaf fonts download once and are cached.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scriptTile(AppState state, ScriptSpec spec) {
    final selected = state.settings.scriptIndex == spec.script.index;
    final prog = _downloadProgress[spec.script];
    return FutureBuilder<bool>(
      future: fontService.isDownloaded(spec.script),
      builder: (context, snap) {
        final downloaded = snap.data ?? false;
        return ListTile(
          leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off),
          title: Text(spec.label),
          subtitle: prog != null
              ? LinearProgressIndicator(value: prog)
              : Text(downloaded ? 'Downloaded' : 'Not downloaded (~1–2 MB)'),
          trailing: downloaded
              ? IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await fontService.delete(spec.script);
                    setState(() {});
                  },
                )
              : const Icon(Icons.download),
          onTap: () => _selectScript(state, spec),
        );
      },
    );
  }

  Future<void> _selectScript(AppState state, ScriptSpec spec) async {
    setState(() => _downloadProgress[spec.script] = 0);
    try {
      await fontService.ensureLoaded(spec.script, onProgress: (p) {
        if (mounted) setState(() => _downloadProgress[spec.script] = p);
      });
      state.updateSettings(state.settings..scriptIndex = spec.script.index);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Font download failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _downloadProgress.remove(spec.script));
    }
  }

  Widget _tajLayoutTile(AppState state) {
    return FutureBuilder<bool>(
      future: tajMushafService.isDownloaded(),
      builder: (context, snap) {
        final downloaded = snap.data ?? false;
        return Column(
          children: [
            RadioListTile<int>(
              value: 1,
              groupValue: state.settings.mushafLayoutIndex,
              title: const Text('Taj Indo-Pak 16-line'),
              subtitle: Text(_tajProgress != null
                  ? 'Downloading…'
                  : downloaded
                      ? 'Indo-Pak Nastaʿleeq · downloaded'
                      : 'Indo-Pak Nastaʿleeq · ~2.8 MB on first use'),
              secondary: _tajProgress != null
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, value: _tajProgress),
                    )
                  : (downloaded
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Delete downloaded data',
                          onPressed: () async {
                            await tajMushafService.delete();
                            if (mounted) setState(() {});
                          },
                        )
                      : const Icon(Icons.download)),
              onChanged: (v) => _selectTaj(state),
            ),
          ],
        );
      },
    );
  }

  Future<void> _selectTaj(AppState state) async {
    state.updateSettings(state.settings..mushafLayoutIndex = 1);
    if (await tajMushafService.isDownloaded()) return;
    setState(() => _tajProgress = 0);
    try {
      await tajMushafService.init(onProgress: (p) {
        if (mounted) setState(() => _tajProgress = p);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Taj data download failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _tajProgress = null);
    }
  }

  Widget _resourceTile(String title, String source, String url) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.link, size: 20),
      title: Text(title),
      subtitle: Text(source),
      trailing: const Icon(Icons.open_in_new, size: 16),
      onTap: () => _openUrl(url),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not open $url')));
      }
    }
  }

  Future<void> _toggleReminder(AppState state, bool enabled) async {
    final notif = context.read<NotificationService>();
    final s = state.settings..reminderEnabled = enabled;
    state.updateSettings(s);
    if (enabled) {
      await notif.requestPermissions();
      await notif.scheduleDaily(s.reminderHour, s.reminderMinute);
    } else {
      await notif.cancel();
    }
  }

  Future<void> _pickTime(AppState state) async {
    final s = state.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
    );
    if (picked == null) return;
    state.updateSettings(s
      ..reminderHour = picked.hour
      ..reminderMinute = picked.minute);
    if (s.reminderEnabled && mounted) {
      await context
          .read<NotificationService>()
          .scheduleDaily(picked.hour, picked.minute);
    }
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary)),
      );
}
