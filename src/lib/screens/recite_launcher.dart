import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/font_service.dart';
import 'memorize_screen.dart';

/// Fetches a portion's ayahs and opens the voice "listener" recite flow.
/// Shows a short loading dialog while the ayahs download.
Future<void> recitePortion(
  BuildContext context,
  Portion portion, {
  required String title,
  bool staged = false,
  bool listen = false,
}) async {
  final state = context.read<AppState>();
  final settings = state.settings;
  final script = QuranScript.values[settings.scriptIndex];
  final spec = specFor(script);
  final api = QuranApi();

  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );

  String? fontFamily;
  List<SessionAyah> items;
  try {
    fontFamily = await fontService
        .ensureLoaded(script)
        .then<String?>((f) => f, onError: (_) => null);
    items = await api.getRange(
      fromSurah: portion.fromSurah,
      fromAyah: portion.fromAyah,
      toSurah: portion.toSurah,
      toAyah: portion.toAyah,
      edition: kReciters[settings.reciterIndex].edition,
      script: spec.assetTextKey,
    );
  } catch (e) {
    navigator.pop(); // close loader
    messenger.showSnackBar(SnackBar(content: Text('Could not load ayahs: $e')));
    return;
  }

  navigator.pop(); // close loader
  if (items.isEmpty) {
    messenger.showSnackBar(const SnackBar(content: Text('No ayahs in range.')));
    return;
  }
  navigator.push(MaterialPageRoute(
    builder: (_) => MemorizeScreen(
      items: items,
      title: title,
      fontFamily: fontFamily,
      startInRecite: !staged && !listen,
      staged: staged,
      autoListen: listen,
    ),
  ));
}
