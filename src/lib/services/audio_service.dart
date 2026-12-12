import 'package:just_audio/just_audio.dart';

/// Thin wrapper around just_audio for per-ayah playback with sequential
/// auto-advance (used by the reader and recite modes).
class AudioService {
  final AudioPlayer player = AudioPlayer();

  Future<void> playUrl(String url) async {
    if (url.isEmpty) return;
    await player.setUrl(url);
    await player.play();
  }

  Future<void> playPlaylist(List<String> urls, {int startIndex = 0}) async {
    final sources = urls
        .where((u) => u.isNotEmpty)
        .map((u) => AudioSource.uri(Uri.parse(u)))
        .toList();
    if (sources.isEmpty) return;
    await player.setAudioSource(
      ConcatenatingAudioSource(children: sources),
      initialIndex: startIndex,
    );
    await player.play();
  }

  Stream<int?> get currentIndexStream => player.currentIndexStream;
  bool get isPlaying => player.playing;

  Future<void> pause() => player.pause();
  Future<void> stop() => player.stop();
  void dispose() => player.dispose();
}
