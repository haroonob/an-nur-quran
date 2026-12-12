import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final logs = state.recentLogs(7);
    final maxY = logs
        .map((l) => (l.ayahsMemorized + l.ayahsReviewed).toDouble())
        .fold<double>(5, (m, v) => v > m ? v : m);

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _tile(context, '${state.currentStreak}', 'Day streak')),
              const SizedBox(width: 12),
              Expanded(child: _tile(context, '${state.totalMemorizedAyahs}', 'Ayahs memorized')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _tile(context, '${state.memorizedSurahCount}', 'Surahs complete')),
              const SizedBox(width: 12),
              Expanded(child: _tile(context, '${(state.completionPercent * 100).toStringAsFixed(1)}%', 'Of Quran')),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Last 7 days',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY + 2,
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                                final i = v.toInt();
                                if (i < 0 || i >= logs.length) {
                                  return const SizedBox();
                                }
                                final date = DateTime.parse(logs[i].date);
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(days[date.weekday - 1],
                                      style: const TextStyle(fontSize: 11)),
                                );
                              },
                            ),
                          ),
                        ),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        barGroups: [
                          for (int i = 0; i < logs.length; i++)
                            BarChartGroupData(x: i, barRods: [
                              BarChartRodData(
                                toY: (logs[i].ayahsMemorized +
                                        logs[i].ayahsReviewed)
                                    .toDouble(),
                                width: 18,
                                borderRadius: BorderRadius.circular(5),
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Ayahs memorized + reviewed each day',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _weakAyahs(context, state),
        ],
      ),
    );
  }

  Widget _weakAyahs(BuildContext context, AppState state) {
    final weak = state.weakAyahs;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.priority_high, size: 20),
                const SizedBox(width: 8),
                const Text('Needs review',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Ayahs you recited with mistakes in Hifz/Nazra mode.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (weak.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Nothing flagged yet — recite in Hifz or Nazra '
                    'mode and weak ayahs will show here.'),
              )
            else
              ...weak.take(15).map((s) {
                final info = surahByNumber(s.surah);
                final pct = (s.lastAccuracy * 100).round();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.red.shade50,
                    child: Text('$pct%',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade700)),
                  ),
                  title: Text('${info.nameEnglish}  ·  Ayah ${s.ayah}'),
                  subtitle: Text(
                      '${s.lastCorrect}/${s.total} words · ${s.attempts} attempt(s)'),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, String value, String label) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}
