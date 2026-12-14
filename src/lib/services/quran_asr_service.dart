import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

/// Downloads and holds the small Quran-specific CTC model used by the beta
/// on-device recognition engine. Model: Abdou/quran-asr-small (MIT) — a
/// zipformer-CTC that outputs Arabic (Uthmani) letters, ~36 MB int8.
class QuranModelService {
  QuranModelService._();
  static final QuranModelService instance = QuranModelService._();

  static const _base =
      'https://huggingface.co/Abdou/quran-asr-small/resolve/main';
  static const _files = {
    'model.int8.onnx': '$_base/model.int8.onnx',
    'tokens.txt': '$_base/tokens.txt',
  };

  bool _ready = false;
  bool get isReady => _ready;

  Future<Directory> _dir() async {
    final d = Directory(p.join((await getApplicationSupportDirectory()).path,
        'quran_asr'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<String> modelPath() async =>
      p.join((await _dir()).path, 'model.int8.onnx');
  Future<String> tokensPath() async =>
      p.join((await _dir()).path, 'tokens.txt');

  /// True once both files are present on device.
  Future<bool> isDownloaded() async {
    final d = await _dir();
    final ok = await File(p.join(d.path, 'model.int8.onnx')).exists() &&
        await File(p.join(d.path, 'tokens.txt')).exists();
    _ready = ok;
    return ok;
  }

  /// Download the model pack (~36 MB). [onProgress] reports 0..1 overall.
  Future<void> download({void Function(double)? onProgress}) async {
    final d = await _dir();
    final client = http.Client();
    try {
      var fileIndex = 0;
      for (final entry in _files.entries) {
        final out = File(p.join(d.path, entry.key));
        if (!await out.exists()) {
          final req = http.Request('GET', Uri.parse(entry.value))
            ..followRedirects = true;
          final resp = await client.send(req);
          if (resp.statusCode != 200) {
            throw Exception('Download failed for ${entry.key} '
                '(HTTP ${resp.statusCode})');
          }
          final total = resp.contentLength ?? 0;
          final sink = out.openWrite();
          var received = 0;
          await for (final chunk in resp.stream) {
            sink.add(chunk);
            received += chunk.length;
            if (total > 0) {
              // Weight the big model file as most of the progress bar.
              final fileFrac = received / total;
              onProgress?.call((fileIndex + fileFrac) / _files.length);
            }
          }
          await sink.close();
        }
        fileIndex++;
        onProgress?.call(fileIndex / _files.length);
      }
      _ready = true;
    } finally {
      client.close();
    }
  }

  Future<void> delete() async {
    _ready = false;
    final d = await _dir();
    if (await d.exists()) await d.delete(recursive: true);
  }
}

/// Beta on-device Quran recognition. Streams microphone PCM into the offline
/// zipformer-CTC model and reports the cumulative recognised Arabic text.
///
/// The model is non-streaming, so we decode a growing buffer on a short timer
/// (~every 0.7 s) — close enough to drive the recite-to-reveal page.
class QuranAsrService {
  sherpa.OfflineRecognizer? _rec;
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _sub;
  Timer? _timer;
  final BytesBuilder _pcm = BytesBuilder(copy: false);
  bool _dirty = false;
  void Function(String text)? _onText;

  static const int _sampleRate = 16000;
  // Cap the buffer so a long session stays cheap (~60 s of 16 kHz mono).
  static const int _maxBytes = _sampleRate * 2 * 60;

  bool get isReady => _rec != null;

  /// Build the recognizer from the downloaded model. Returns false if the
  /// model is missing or sherpa fails to initialise.
  Future<bool> init() async {
    if (_rec != null) return true;
    if (!await QuranModelService.instance.isDownloaded()) return false;
    try {
      sherpa.initBindings();
      final model = await QuranModelService.instance.modelPath();
      final tokens = await QuranModelService.instance.tokensPath();
      final config = sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          zipformerCtc: sherpa.OfflineZipformerCtcModelConfig(model: model),
          tokens: tokens,
          numThreads: 2,
          debug: false,
        ),
        decodingMethod: 'greedy_search',
      );
      _rec = sherpa.OfflineRecognizer(config);
      return true;
    } catch (_) {
      _rec = null;
      return false;
    }
  }

  /// Start listening. [onText] is called with the cumulative transcript as it
  /// grows. Returns false if init/permission/mic failed.
  Future<bool> start(void Function(String text) onText) async {
    if (!await init()) return false;
    _onText = onText;
    _recorder = AudioRecorder();
    if (!await _recorder!.hasPermission()) {
      await _recorder!.dispose();
      _recorder = null;
      return false;
    }
    _pcm.clear();
    _dirty = false;
    try {
      final stream = await _recorder!.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _sampleRate,
        numChannels: 1,
      ));
      _sub = stream.listen((chunk) {
        if (_pcm.length < _maxBytes) {
          _pcm.add(chunk);
          _dirty = true;
        }
      });
      _timer = Timer.periodic(
          const Duration(milliseconds: 700), (_) => _decode());
      return true;
    } catch (_) {
      await stop();
      return false;
    }
  }

  void _decode() {
    if (!_dirty || _rec == null) return;
    _dirty = false;
    final bytes = _pcm.toBytes();
    if (bytes.length < 2) return;
    final samples = _toFloat(bytes);
    try {
      final stream = _rec!.createStream();
      stream.acceptWaveform(samples: samples, sampleRate: _sampleRate);
      _rec!.decode(stream);
      final text = _rec!.getResult(stream).text;
      stream.free();
      if (text.trim().isNotEmpty) _onText?.call(text.replaceAll('▁', ' '));
    } catch (_) {/* skip this decode pass */}
  }

  static Float32List _toFloat(Uint8List bytes) {
    final n = bytes.length ~/ 2;
    final out = Float32List(n);
    final bd = ByteData.sublistView(bytes);
    for (var i = 0; i < n; i++) {
      out[i] = bd.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _sub?.cancel();
    _sub = null;
    try {
      await _recorder?.stop();
    } catch (_) {}
    await _recorder?.dispose();
    _recorder = null;
    _pcm.clear();
  }

  Future<void> dispose() async {
    await stop();
    _rec?.free();
    _rec = null;
  }
}
