import 'package:flutter/material.dart';

import '../data/quran_data.dart';
import '../models/models.dart';

/// Lets the user pick a cross-surah ayah range and returns it as a [Portion]
/// via Navigator.pop. Used to set the Sabak and for free practice.
class PortionPickerScreen extends StatefulWidget {
  final String title;
  final Portion? initial;
  const PortionPickerScreen({super.key, required this.title, this.initial});

  @override
  State<PortionPickerScreen> createState() => _PortionPickerScreenState();
}

class _PortionPickerScreenState extends State<PortionPickerScreen> {
  late int _fromSurah = widget.initial?.fromSurah ?? 1;
  late int _fromAyah = widget.initial?.fromAyah ?? 1;
  late int _toSurah = widget.initial?.toSurah ?? 1;
  late int _toAyah = widget.initial?.toAyah ?? surahByNumber(1).ayahCount;

  void _normalize() {
    _fromAyah = _fromAyah.clamp(1, surahByNumber(_fromSurah).ayahCount);
    _toSurah = _toSurah.clamp(_fromSurah, kTotalSurahs);
    _toAyah = _toAyah.clamp(1, surahByNumber(_toSurah).ayahCount);
    // Keep "to" at or after "from".
    if (_toSurah == _fromSurah && _toAyah < _fromAyah) _toAyah = _fromAyah;
  }

  @override
  Widget build(BuildContext context) {
    _normalize();
    final portion = Portion(_fromSurah, _fromAyah, _toSurah, _toAyah);
    final valid = globalAyahNumber(_toSurah, _toAyah) >=
        globalAyahNumber(_fromSurah, _fromAyah);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('From', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(flex: 3, child: _surahDrop(_fromSurah, (v) {
              setState(() {
                _fromSurah = v;
                _fromAyah = 1;
              });
            })),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: _ayahDrop(_fromSurah, _fromAyah, (v) {
              setState(() => _fromAyah = v);
            })),
          ]),
          const SizedBox(height: 24),
          const Text('To', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(flex: 3, child: _surahDrop(_toSurah, (v) {
              setState(() {
                _toSurah = v;
                _toAyah = 1;
              });
            }, min: _fromSurah)),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: _ayahDrop(_toSurah, _toAyah, (v) {
              setState(() => _toAyah = v);
            })),
          ]),
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(portion.describe(),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                      '${portion.ayahCount} ayahs · about ${portion.lines} lines · '
                      'Juz ${portion.juz}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Use this portion'),
            onPressed:
                valid ? () => Navigator.pop(context, portion) : null,
          ),
        ],
      ),
    );
  }

  Widget _surahDrop(int value, ValueChanged<int> onChanged, {int min = 1}) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Surah', isDense: true),
      items: [
        for (int s = min; s <= kTotalSurahs; s++)
          DropdownMenuItem(
              value: s, child: Text('$s. ${surahByNumber(s).nameEnglish}')),
      ],
      onChanged: (v) => v == null ? null : onChanged(v),
    );
  }

  Widget _ayahDrop(int surah, int value, ValueChanged<int> onChanged) {
    final count = surahByNumber(surah).ayahCount;
    final v = value.clamp(1, count);
    return DropdownButtonFormField<int>(
      initialValue: v,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Ayah', isDense: true),
      items: [
        for (int a = 1; a <= count; a++)
          DropdownMenuItem(value: a, child: Text('$a')),
      ],
      onChanged: (v) => v == null ? null : onChanged(v),
    );
  }
}
