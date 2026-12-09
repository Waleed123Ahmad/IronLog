import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/progression.dart';
import '../models.dart';
import '../logic/units.dart';
import '../state/app_state.dart';
import '../theme.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key, required this.summary});
  final WorkoutSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.unit;
    final w = summary.workout;
    final prev = summary.previousSameRoutine;

    String delta(double now, double before) {
      if (before <= 0) return '';
      final pct = ((now - before) / before * 100).round();
      return pct >= 0 ? '+$pct%' : '$pct%';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Workout complete'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(w.name,
              style: display(32)),
          Text(DateFormat.yMMMEd().add_jm().format(w.start), style: const TextStyle(color: Colors.white60)),
          if (w.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(w.note!, style: const TextStyle(color: Palette.mint, height: 1.4)),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat('Duration', fmtDuration(w.duration)),
              _Stat('Volume', fmtVolume(w.volume, u)),
              _Stat('Sets', '${w.doneSetCount}'),
            ],
          ),
          if (summary.records.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(margin: const EdgeInsets.symmetric(vertical: 5),
              color: recordGold.withValues(alpha: 0.15),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('↑ ${summary.records.length} new record${summary.records.length == 1 ? '' : 's'}',
                        style: display(18, color: recordGold)),
                    const SizedBox(height: 6),
                    for (final r in summary.records) Text(r),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Card(margin: const EdgeInsets.symmetric(vertical: 5),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Compared with before', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (prev != null)
                    Text('Last ${prev.name} (${DateFormat.MMMd().format(prev.start)}): '
                        '${fmtVolume(prev.volume, u)} → ${fmtVolume(w.volume, u)} '
                        '${delta(w.volume, prev.volume)}'),
                  Text('This week: ${fmtVolume(summary.weekVolume, u)}'
                      '${summary.lastWeekVolume > 0 ? ' vs ${fmtVolume(summary.lastWeekVolume, u)} by this point last week '
                          '${delta(summary.weekVolume, summary.lastWeekVolume)}' : ''}'),
                ],
              ),
            ),
          ),
          if (summary.progression.isNotEmpty)
            Card(margin: const EdgeInsets.symmetric(vertical: 5),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Next session', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 8),
                    for (final p in summary.progression)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(_icon(p.outcome), size: 18, color: _color(p.outcome)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(s.exercise(p.exerciseId).name)),
                            Text(_label(p, u), style: TextStyle(color: _color(p.outcome))),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Card(margin: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              children: [
                for (final e in w.exercises)
                  ListTile(
                    title: Text(s.exercise(e.exerciseId).name),
                    subtitle: Text(e.sets.map((x) => fmtSetShort(x, u)).join('   ')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
        ],
      ),
    );
  }

  static IconData _icon(ProgressionOutcome o) => switch (o) {
        ProgressionOutcome.increased => Icons.arrow_upward,
        ProgressionOutcome.failed => Icons.replay,
        ProgressionOutcome.deloaded => Icons.arrow_downward,
        ProgressionOutcome.notPerformed => Icons.remove,
      };

  static Color _color(ProgressionOutcome o) => switch (o) {
        ProgressionOutcome.increased => success,
        ProgressionOutcome.failed => Colors.white70,
        ProgressionOutcome.deloaded => Colors.orangeAccent,
        ProgressionOutcome.notPerformed => Colors.white38,
      };

  static String _label(ProgressionChange p, Unit u) => switch (p.outcome) {
        ProgressionOutcome.increased => '${fmtWeight(p.to!, u)} (+${fmtWeight(p.to! - p.from!, u)})',
        ProgressionOutcome.failed => 'Repeat ${fmtWeight(p.to!, u)}',
        ProgressionOutcome.deloaded => 'Deload to ${fmtWeight(p.to!, u)}',
        ProgressionOutcome.notPerformed => 'Skipped',
      };
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          margin: const EdgeInsets.all(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              children: [
                FittedBox(
                    child: Text(value, style: display(24))),
                Text(label, style: const TextStyle(color: Colors.white60)),
              ],
            ),
          ),
        ),
      );
}
