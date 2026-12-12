import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/font_service.dart';
import '../services/mushaf_service.dart';
import 'memorize_screen.dart';
import 'mushaf_page_screen.dart';
import 'taj_mushaf_screen.dart';

/// Opens the Mushaf page in recite-to-reveal (Hifz) mode for a surah — the
/// full page is shown with its ayah medallions; the words are hidden and
/// appear as you recite. Respects the user's Mushaf layout choice.
Future<void> openMushafHifz(
  BuildContext context,
  int surah, {
  String? title,
}) async {
  final state = context.read<AppState>();
  final layout = state.settings.mushafLayoutIndex;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (layout == 1) {
    navigator.push(MaterialPageRoute(
      builder: (_) => TajMushafScreen(
        initialSurah: surah,
        title: title,
        startInHifz: true,
      ),
    ));
    return;
  }
  try {
    final pages = await mushafService.pagesForSurah(surah);
    navigator.push(MaterialPageRoute(
      builder: (_) => MushafPageScreen(
        initialPage: pages.first,
        title: title,
        startInHifz: true,
      ),
    ));
  } catch (e) {
    messenger.showSnackBar(
        SnackBar(content: Text('Could not open the Mushaf page: $e')));
  }
}

/// Fetches a portion's ayahs and opens the voice "listener" recite flow.
/// Shows a short loading dialog while the ayahs download.
Future<void> recitePortion(
  BuildContext context,
  Portion portion, {
  required String title,
  bool staged = false,
  bool listen = false,
  bool repeat = false,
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
      startInRecite: !staged && !listen && !repeat,
      staged: staged,
      autoListen: listen,
      autoRepeat: repeat,
    ),
  ));
}
