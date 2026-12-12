import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../services/quran_api.dart';
import '../services/speech_service.dart';
import '../services/audio_service.dart';

/// Two memorization aids:
///  • Test mode  — words are hidden; tap to peek, reveal progressively.
///  • Recite mode — on-device speech recognition follows your voice and
///    highlights the words you've recited (best-effort; not tajweed grading).
class MemorizeScreen extends StatefulWidget {
  /// The continuous list of ayahs for this session (may span several surahs).
  final List<SessionAyah> items;
  final String title;
  final String? fontFamily;
  final bool startInRecite; // open directly in the voice "listener" (Hifz) mode
  const MemorizeScreen({
    super.key,
    required this.items,
    required this.title,
    this.fontFamily,
    this.startInRecite = false,
  });

  @override
  State<MemorizeScreen> createState() => _MemorizeScreenState();
}

enum _Mode { test, recite, read }

class _MemorizeScreenState extends State<MemorizeScreen> {
  final _speech = SpeechService();
  late _Mode _mode = widget.startInRecite ? _Mode.recite : _Mode.test;

  // Test mode state
  int _ayahIndex = 0;
  final Set<int> _revealedWords = {};
  bool _revealAll = false;
  int _manualReveal = 0; // Hifz: words revealed by tapping, without voice

  // Recite mode state
  bool _listening = false;
  String _heard = '';
  RecitationAlignment? _align;

  // Audio read-along (Nazra) state
  final _audio = AudioService();
  bool _audioPlaying = false;
  int _audioWord = -1; // word index currently being recited by the audio
  StreamSubscription? _posSub;
  StreamSubscription? _stateSub;
  late final AppState _appState;

  SessionAyah get _item => widget.items[_ayahIndex];

  List<String> get _currentWords =>
      _item.text.trim().split(RegExp(r'\s+'));

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    // Approximate "karaoke" highlight: spread the ayah's words evenly across
    // the audio duration (the API gives per-ayah audio, not word timings).
    _posSub = _audio.player.positionStream.listen((pos) {
      final dur = _audio.player.duration;
      if (!_audioPlaying || dur == null || dur.inMilliseconds == 0) return;
      final frac = pos.inMilliseconds / dur.inMilliseconds;
      final idx = (frac * _currentWords.length).floor();
      if (idx != _audioWord) setState(() => _audioWord = idx);
    });
    _stateSub = _audio.player.playerStateStream.listen((st) {
      final playing = st.playing && st.processingState != ProcessingState.completed;
      if (playing != _audioPlaying) setState(() => _audioPlaying = playing);
      if (st.processingState == ProcessingState.completed) {
        setState(() => _audioWord = -1);
      }
    });
  }

  @override
  void dispose() {
    _recordCurrent();
    _speech.cancel();
    _posSub?.cancel();
    _stateSub?.cancel();
    _audio.dispose();
    super.dispose();
  }

  /// Persist the current ayah's recitation accuracy (if any) to Stats.
  void _recordCurrent() {
    final a = _align;
    if (a == null) return;
    final correct =
        a.states.where((s) => s == WordState.correct).length;
    final total = a.reached; // words actually attempted
    if (total > 0) {
      _appState.recordRecitation(_item.surah, _item.ayah, correct, total);
    }
  }

  Future<void> _toggleAudio() async {
    if (_audioPlaying) {
      await _audio.pause();
    } else {
      await _audio.playUrl(_item.audioUrl);
    }
  }

  void _nextAyah() {
    if (_ayahIndex < widget.items.length - 1) {
      _recordCurrent();
      setState(() {
        _ayahIndex++;
        _resetAyahState();
      });
    }
  }

  void _prevAyah() {
    if (_ayahIndex > 0) {
      _recordCurrent();
      setState(() {
        _ayahIndex--;
        _resetAyahState();
      });
    }
  }

  void _resetAyahState() {
    _revealedWords.clear();
    _revealAll = false;
    _manualReveal = 0;
    _heard = '';
    _align = null;
    _speech.cancel();
    _listening = false;
    _audio.stop();
    _audioPlaying = false;
    _audioWord = -1;
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      _recordCurrent();
      return;
    }
    final ok = await _speech.init();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Speech recognition unavailable or permission denied')));
      }
      return;
    }
    _speech.onError = (msg) {
      if (!mounted) return;
      setState(() => _listening = false);
      final arabic = msg.toLowerCase().contains('language') ||
          msg.toLowerCase().contains('locale');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(arabic
              ? 'Arabic speech not available here. Install Arabic voice input '
                  '(Settings → Languages & input → Voice), or use "Reveal next '
                  'word".'
              : 'Speech error: $msg')));
    };
    _speech.onStatus = (s) {
      if (mounted && (s == 'notListening' || s == 'done')) {
        setState(() => _listening = false);
      }
    };
    setState(() => _listening = true);
    await _speech.listen(onResult: (words, isFinal) {
      final a = alignRecitation(_currentWords, words);
      setState(() {
        _heard = words;
        _align = a;
      });
      if (a.reached >= _currentWords.length && isFinal) {
        _speech.stop();
        setState(() => _listening = false);
        _recordCurrent();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
            child: SegmentedButton<_Mode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: _Mode.test,
                    icon: Icon(Icons.visibility_off, size: 18),
                    label: Text('Test')),
                ButtonSegment(
                    value: _Mode.recite,
                    icon: Icon(Icons.mic, size: 18),
                    label: Text('Hifz')),
                ButtonSegment(
                    value: _Mode.read,
                    icon: Icon(Icons.menu_book, size: 18),
                    label: Text('Nazra')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) {
                _speech.cancel();
                setState(() {
                  _mode = s.first;
                  _listening = false;
                });
              },
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
                '${surahByNumber(_item.surah).nameEnglish} ${_item.ayah}'
                '   ·   ${_ayahIndex + 1} of ${widget.items.length} in session',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: _mode == _Mode.test
                    ? _testView()
                    : _reciteView(hideUntilReached: _mode == _Mode.recite),
              ),
            ),
            _controls(),
          ],
        ),
      ),
    );
  }

  // ---- Test mode -----------------------------------------------------------
  Widget _testView() {
    final words = _currentWords;
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          textDirection: TextDirection.rtl,
          spacing: 10,
          runSpacing: 14,
          children: [
            for (int i = 0; i < words.length; i++)
              GestureDetector(
                onTap: () => setState(() {
                  if (_revealedWords.contains(i)) {
                    _revealedWords.remove(i);
                  } else {
                    _revealedWords.add(i);
                  }
                }),
                child: _wordChip(
                  words[i],
                  revealed: _revealAll || _revealedWords.contains(i),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        TextButton.icon(
          onPressed: () => setState(() => _revealAll = !_revealAll),
          icon: Icon(_revealAll ? Icons.visibility_off : Icons.visibility),
          label: Text(_revealAll ? 'Hide all' : 'Reveal all'),
        ),
        Text('Tap a word to peek',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _wordChip(String word, {required bool revealed}) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: revealed ? Colors.transparent : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: revealed ? Colors.transparent : scheme.outlineVariant),
      ),
      child: Text(
        revealed ? word : '• • •',
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: revealed ? widget.fontFamily : null,
          fontSize: revealed ? 30 : 18,
          height: 2.0,
          color: revealed ? null : scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  // ---- Recite (Hifz) & Reading (Nazra) modes -------------------------------
  // hideUntilReached=true  -> Hifz: words hidden until recited (memory test)
  // hideUntilReached=false -> Nazra: full text shown, marked as you read
  Widget _reciteView({required bool hideUntilReached}) {
    final words = _currentWords;
    final states = _align?.states;
    final reached = _align?.reached ?? 0;
    final correct =
        states?.where((s) => s == WordState.correct).length ?? 0;
    final wrong = states?.where((s) => s == WordState.wrong).length ?? 0;
    final info = surahByNumber(_item.surah);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Surah name + ayah reference
        Text(info.nameEnglish,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text('${info.nameArabic}  ·  Ayah ${_item.ayah}',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 24),

        // Words: hidden until recited, then green (correct) / red (wrong).
        Wrap(
          alignment: WrapAlignment.center,
          textDirection: TextDirection.rtl,
          spacing: 10,
          runSpacing: 16,
          children: [
            for (int i = 0; i < words.length; i++)
              _reciteWord(words[i], i, states, reached, scheme,
                  hideUntilReached: hideUntilReached),
          ],
        ),
        const SizedBox(height: 24),
        LinearProgressIndicator(
          value: words.isEmpty ? 0 : reached / words.length,
          minHeight: 8,
        ),
        const SizedBox(height: 12),
        if (_align != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _tag('✓ $correct correct', Colors.green.shade700),
              const SizedBox(width: 12),
              if (wrong > 0) _tag('✕ $wrong to review', Colors.red.shade700),
            ],
          ),
        const SizedBox(height: 10),
        if (_heard.isNotEmpty)
          Text('Heard: $_heard',
              textDirection: TextDirection.rtl,
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Text(
          _listening
              ? 'Listening… recite the ayah aloud.'
              : 'Tap "Start reciting", then recite. Words appear as you say '
                  'them — green = matched, red = check again.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Text(
          'Place-tracking via the device’s Arabic speech recognition — '
          'guidance, not a tajweed grader.',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: scheme.outline),
        ),
      ],
    );
  }

  Widget _reciteWord(String word, int i, List<WordState>? states, int reached,
      ColorScheme scheme,
      {required bool hideUntilReached}) {
    final state = states == null ? WordState.pending : states[i];

    // Hifz mode: hide the word with a placeholder until it has been recited
    // (or manually revealed by tapping "Reveal next word").
    if (hideUntilReached && state == WordState.pending && i >= _manualReveal) {
      return Container(
        width: 44,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text('•••',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14)),
      );
    }

    // Colors by state. In Nazra, pending words are shown in normal ink; the
    // word currently expected gets a subtle highlight.
    Color? color;
    Color? bg;
    if (state == WordState.correct) color = Colors.green.shade700;
    if (state == WordState.wrong) color = Colors.red.shade700;
    if (!hideUntilReached && state == WordState.pending && i == reached) {
      bg = scheme.primaryContainer;
    }
    // Audio read-along "karaoke" highlight takes precedence while playing.
    if (_audioPlaying && i == _audioWord) {
      bg = scheme.tertiaryContainer;
      color = scheme.onTertiaryContainer;
    }

    return Container(
      padding: bg != null
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
          : EdgeInsets.zero,
      decoration: bg != null
          ? BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(8))
          : null,
      child: Text(
        word,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: widget.fontFamily,
          fontSize: 30,
          height: 2.0,
          color: color,
          fontWeight: FontWeight.w600,
          decoration:
              state == WordState.wrong ? TextDecoration.underline : null,
          decorationColor: Colors.red.shade700,
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  // ---- Shared bottom controls ---------------------------------------------
  Widget _controls() {
    return Column(
      children: [
        if (_mode == _Mode.read)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              onPressed: _item.audioUrl.isEmpty ? null : _toggleAudio,
              icon: Icon(_audioPlaying
                  ? Icons.pause_circle
                  : Icons.volume_up),
              label: Text(_audioPlaying ? 'Pause audio' : 'Listen (read-along)'),
            ),
          ),
        if (_mode == _Mode.recite)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              onPressed: _manualReveal >= _currentWords.length
                  ? null
                  : () => setState(() => _manualReveal++),
              icon: const Icon(Icons.visibility),
              label: const Text('Reveal next word'),
            ),
          ),
        if (_mode == _Mode.recite || _mode == _Mode.read)
          FilledButton.icon(
            onPressed: _toggleListen,
            icon: Icon(_listening ? Icons.stop : Icons.mic),
            label: Text(_listening
                ? 'Stop'
                : (_mode == _Mode.read ? 'Start reading' : 'Start reciting')),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _ayahIndex > 0 ? _prevAyah : null,
                icon: const Icon(Icons.chevron_left),
                label: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _ayahIndex < widget.items.length - 1 ? _nextAyah : null,
                icon: const Icon(Icons.chevron_right),
                label: const Text('Next'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () {
            context
                .read<AppState>()
                .setMemorizedAyahs(_item.surah, _item.ayah);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    'Marked ${surahByNumber(_item.surah).nameEnglish} memorized up to ayah ${_item.ayah}')));
          },
          icon: const Icon(Icons.check),
          label: const Text('I know this ayah'),
        ),
      ],
    );
  }
}
