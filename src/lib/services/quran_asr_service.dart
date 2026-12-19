import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

/// Downloads and holds the on-device Quran recognition model used by the beta
/// engine.
///
/// Model: a sherpa-onnx int8 conversion of **tarteel-ai/whisper-base-ar-quran**
/// (Apache-2.0) — a Whisper-base fine-tuned on Quran recitation (the "everyayah"
/// dataset). Whisper gives far better recitation accuracy than a tiny
/// letter-CTC, at the cost of a larger download (~160 MB) and non-streaming
/// decoding (max 30 s of audio per pass). Source repo:
/// huggingface.co/Osoo99/quran-whisper-sherpa-int8 (Apache-2.0).
class QuranModelService {
  QuranModelService._();
  static final QuranModelService instance = QuranModelService._();

  static const _base =
      'https://huggingface.co/Osoo99/quran-whisper-sherpa-int8/resolve/main';
  // Whisper needs a separate encoder, decoder and tokens file.
  static const _encoderName = 'custom-encoder.int8.onnx';
  static const _decoderName = 'custom-decoder.int8.onnx';
  static const _tokensName = 'custom-tokens.txt';
  static const _files = {
    _encoderName: '$_base/$_encoderName',
    _decoderName: '$_base/$_decoderName',
    _tokensName: '$_base/$_tokensName',
  };

  /// Approximate total download size, for the Settings UI.
  static const String approxSize = '~160 MB';

  bool _ready = false;
  bool get isReady => _ready;

  Future<Directory> _dir() async {
    final d = Directory(
        p.join((await getApplicationSupportDirectory()).path, 'quran_asr_w'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<String> encoderPath() async =>
      p.join((await _dir()).path, _encoderName);
  Future<String> decoderPath() async =>
      p.join((await _dir()).path, _decoderName);
  Future<String> tokensPath() async => p.join((await _dir()).path, _tokensName);

  /// True once all model files are present on device.
  Future<bool> isDownloaded() async {
    final d = await _dir();
    final ok = await File(p.join(d.path, _encoderName)).exists() &&
        await File(p.join(d.path, _decoderName)).exists() &&
        await File(p.join(d.path, _tokensName)).exists();
    _ready = ok;
    return ok;
  }

  /// Download the model pack. [onProgress] reports 0..1 overall. Files download
  /// to a temporary name and are renamed on completion so a half-finished file
  /// is never mistaken for a complete one.
  Future<void> download({void Function(double)? onProgress}) async {
    final d = await _dir();
    final client = http.Client();
    try {
      var fileIndex = 0;
      for (final entry in _files.entries) {
        final out = File(p.join(d.path, entry.key));
        if (!await out.exists()) {
          final tmp = File('${out.path}.part');
          final req = http.Request('GET', Uri.parse(entry.value))
            ..followRedirects = true;
          final resp = await client.send(req);
          if (resp.statusCode != 200) {
            throw Exception(
                'Download failed for ${entry.key} (HTTP ${resp.statusCode})');
          }
          final total = resp.contentLength ?? 0;
          final sink = tmp.openWrite();
          var received = 0;
          await for (final chunk in resp.stream) {
            sink.add(chunk);
            received += chunk.length;
            if (total > 0) {
              final fileFrac = received / total;
              onProgress?.call((fileIndex + fileFrac) / _files.length);
            }
          }
          await sink.close();
          await tmp.rename(out.path);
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
/// Quran-Whisper model and reports the cumulative recognised Arabic text.
///
/// Whisper is non-streaming, so we decode a rolling buffer (up to 30 s, the
/// Whisper window) on a timer. Decoding is heavier than a tiny CTC, so a guard
/// prevents overlapping decode passes and the interval is longer.
class QuranAsrService {
  sherpa.OfflineRecognizer? _rec;
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _sub;
  Timer? _timer;
  final BytesBuilder _pcm = BytesBuilder(copy: false);
  bool _dirty = false;
  bool _decoding = false; // guard: never run two decode passes at once
  void Function(String text)? _onText;

  static const int _sampleRate = 16000;
  // Whisper processes at most 30 s per call; keep the rolling buffer to that.
  static const int _maxBytes = _sampleRate * 2 * 30;
  static const Duration _decodeEvery = Duration(milliseconds: 1500);

  bool get isReady => _rec != null;

  /// Build the recognizer from the downloaded Whisper model. Returns false if
  /// the model is missing or sherpa fails to initialise.
  Future<bool> init() async {
    if (_rec != null) return true;
    if (!await QuranModelService.instance.isDownloaded()) return false;
    try {
      sherpa.initBindings();
      final encoder = await QuranModelService.instance.encoderPath();
      final decoder = await QuranModelService.instance.decoderPath();
      final tokens = await QuranModelService.instance.tokensPath();
      final config = sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          whisper: sherpa.OfflineWhisperModelConfig(
            encoder: encoder,
            decoder: decoder,
            language: 'ar',
            task: 'transcribe',
          ),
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
        // Once the 30 s window is full, drop the oldest half so the most recent
        // recitation is always in the window (a sliding window, not a hard stop).
        if (_pcm.length >= _maxBytes) {
          final keep = _pcm.toBytes().sublist(_maxBytes ~/ 2);
          _pcm.clear();
          _pcm.add(keep);
        }
        _pcm.add(chunk);
        _dirty = true;
      });
      _timer = Timer.periodic(_decodeEvery, (_) => _decode());
      return true;
    } catch (_) {
      await stop();
      return false;
    }
  }

  Future<void> _decode() async {
    if (_decoding || !_dirty || _rec == null) return;
    _decoding = true;
    _dirty = false;
    try {
      final bytes = _pcm.toBytes();
      if (bytes.length < 2) return;
      final samples = _toFloat(bytes);
      final stream = _rec!.createStream();
      stream.acceptWaveform(samples: samples, sampleRate: _sampleRate);
      _rec!.decode(stream);
      final text = _rec!.getResult(stream).text;
      stream.free();
      if (text.trim().isNotEmpty) _onText?.call(text.replaceAll('▁', ' '));
    } catch (_) {
      /* skip this decode pass */
    } finally {
      _decoding = false;
    }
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
