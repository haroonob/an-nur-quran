import 'package:flutter/material.dart';

import '../models/models.dart';

/// Resolve a [ReaderPalette] for the Mushaf page from the chosen reader theme.
/// 0 = auto (follows app brightness), 1 = light, 2 = dark, 3 = green.
ReaderPalette readerPalette(BuildContext context, int theme) {
  switch (theme) {
    case 1:
      return const ReaderPalette(
          Color(0xFFF7F4EC), Color(0xFF1A1A1A), Color(0x33000000));
    case 2:
      return const ReaderPalette(
          Color(0xFF0E0E0E), Color(0xFFE8E4D8), Color(0x33FFFFFF));
    case 3:
      return const ReaderPalette(
          Color(0xFF0D3D26), Color(0xFFF3EFE2), Color(0x33FFFFFF));
    case 0:
    default:
      final dark = Theme.of(context).brightness == Brightness.dark;
      return dark
          ? const ReaderPalette(
              Color(0xFF12120F), Color(0xFFE8E4D8), Color(0x33FFFFFF))
          : const ReaderPalette(
              Color(0xFFF8FBF6), Color(0xFF14321F), Color(0x22000000));
  }
}

const List<String> kReaderThemeNames = ['Auto', 'Light', 'Dark', 'Green'];

/// A bottom sheet to pick the Mushaf reader theme. [onChanged] fires with the
/// new index; the caller persists it and rebuilds.
Future<void> showReaderThemeSheet(
  BuildContext context, {
  required int current,
  required ValueChanged<int> onChanged,
}) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return StatefulBuilder(builder: (ctx, setSheet) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reader theme',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < kReaderThemeNames.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _ThemeChip(
                          index: i,
                          selected: current == i,
                          onTap: () {
                            current = i;
                            onChanged(i);
                            setSheet(() {});
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      });
    },
  );
}

class _ThemeChip extends StatelessWidget {
  final int index;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeChip(
      {required this.index, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pal = readerPalette(context, index);
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            height: 56,
            decoration: BoxDecoration(
              color: pal.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? cs.primary : cs.outlineVariant,
                width: selected ? 3 : 1,
              ),
            ),
            alignment: Alignment.center,
            child: Text('ب',
                style: TextStyle(
                    color: pal.ink, fontSize: 22, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          Text(kReaderThemeNames[index],
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
