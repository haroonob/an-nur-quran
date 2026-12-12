import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/content_service.dart';
import '../state/app_state.dart';

/// Manage downloadable translation packs and tafsir, and choose which are active.
class ContentLibraryScreen extends StatefulWidget {
  const ContentLibraryScreen({super.key});

  @override
  State<ContentLibraryScreen> createState() => _ContentLibraryScreenState();
}

class _ContentLibraryScreenState extends State<ContentLibraryScreen> {
  final _svc = ContentService.instance;
  final Set<String> _downloaded = {};
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    for (final t in kTranslations) {
      if (await _svc.isTranslationDownloaded(t.id)) _downloaded.add(t.id);
    }
    if (mounted) setState(() {});
  }

  Future<void> _download(TranslationEdition t) async {
    setState(() => _busy.add(t.id));
    final messenger = ScaffoldMessenger.of(context);
    final state = context.read<AppState>();
    try {
      await _svc.downloadTranslation(t.id);
      _downloaded.add(t.id);
      // Auto-activate the first pack a user downloads.
      final s = state.settings;
      if (!s.activeTranslations.contains(t.id)) {
        s.activeTranslations.add(t.id);
        state.updateSettings(s);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Download failed: $e')));
    } finally {
      if (mounted) setState(() => _busy.remove(t.id));
    }
  }

  Future<void> _delete(TranslationEdition t) async {
    final state = context.read<AppState>();
    await _svc.deleteTranslation(t.id);
    _downloaded.remove(t.id);
    final s = state.settings;
    if (s.activeTranslations.remove(t.id)) state.updateSettings(s);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final active = state.settings.activeTranslations;
    final activeTafsir = state.settings.activeTafsirId;

    // Group translations by language for a tidy list.
    final byLang = <String, List<TranslationEdition>>{};
    for (final t in kTranslations) {
      byLang.putIfAbsent(t.language, () => []).add(t);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Translations & Tafsir')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Download a translation to read it under each ayah. '
              'Downloads are one-time (~1–2 MB) and work offline afterwards.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const _SectionHeader('Translations'),
          for (final lang in byLang.keys) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Text(lang,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.primary)),
            ),
            for (final t in byLang[lang]!)
              _translationTile(t, active, state),
          ],
          const Divider(height: 32),
          const _SectionHeader('Tafsir'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Tafsir opens when you tap an ayah in the reader. '
              'Pages are fetched as you read and cached for offline use.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          for (final tf in kTafsirs)
            RadioListTile<int?>(
              value: tf.id,
              groupValue: activeTafsir,
              onChanged: (v) {
                final s = state.settings;
                s.activeTafsirId = v;
                state.updateSettings(s);
              },
              title: Text(tf.name),
              subtitle: Text('${tf.language} · ${tf.author}'),
            ),
          RadioListTile<int?>(
            value: null,
            groupValue: activeTafsir,
            onChanged: (v) {
              final s = state.settings;
              s.activeTafsirId = null;
              state.updateSettings(s);
            },
            title: const Text('None'),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'Credits: Quran translations via the fawazahmed0 Quran API; '
              'tafsir via the Quran.com API. Each work remains the property of '
              'its author/publisher and is used here for study and worship.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _translationTile(
      TranslationEdition t, List<String> active, AppState state) {
    final downloaded = _downloaded.contains(t.id);
    final busy = _busy.contains(t.id);
    final isActive = active.contains(t.id);
    return ListTile(
      title: Text(t.name),
      subtitle: Text(t.author),
      leading: downloaded
          ? Checkbox(
              value: isActive,
              onChanged: (v) {
                final s = state.settings;
                if (v == true) {
                  if (!s.activeTranslations.contains(t.id)) {
                    s.activeTranslations.add(t.id);
                  }
                } else {
                  s.activeTranslations.remove(t.id);
                }
                state.updateSettings(s);
              },
            )
          : const Icon(Icons.translate_outlined),
      trailing: busy
          ? const SizedBox(
              width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
          : downloaded
              ? IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove download',
                  onPressed: () => _delete(t),
                )
              : IconButton(
                  icon: const Icon(Icons.download_outlined),
                  tooltip: 'Download',
                  onPressed: () => _download(t),
                ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );
}
