import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/progression.dart';
import '../models.dart';
import '../logic/units.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../l10n/l10n.dart';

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
      appBar: AppBar(title: Text(t('Workout complete')), automaticallyImplyLeading: false),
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
              _Stat(t('Duration'), fmtDuration(w.duration)),
              _Stat(t('Volume'), fmtVolume(w.volume, u)),
              _Stat(t('Sets'), '${w.doneSetCount}'),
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
                    Text(tn(summary.records.length, '↑ {0} new record', '↑ {0} new records'),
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
                  Text(t('Compared with before'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (prev != null)
                    Text(t('Last {0} ({1}): {2} → {3} {4}', [prev.name, DateFormat.MMMd().format(prev.start), fmtVolume(prev.volume, u), fmtVolume(w.volume, u), delta(w.volume, prev.volume)])),
                  Text(summary.lastWeekVolume > 0
                        ? t('This week: {0} vs {1} by this point last week {2}', [fmtVolume(summary.weekVolume, u), fmtVolume(summary.lastWeekVolume, u), delta(summary.weekVolume, summary.lastWeekVolume)])
                        : t('This week: {0}', [fmtVolume(summary.weekVolume, u)])),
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
                    Text(t('Next session'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 8),
                    for (final p in summary.progression)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(_icon(p.outcome), size: 18, color: _color(p.outcome)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(s.exercise(p.exerciseId).label)),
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
                    title: Text(s.exercise(e.exerciseId).label),
                    subtitle: Text(e.sets.map((x) => fmtSetShort(x, u)).join('   ')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('Done'))),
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
        ProgressionOutcome.failed => t('Repeat {0}', [fmtWeight(p.to!, u)]),
        ProgressionOutcome.deloaded => t('Deload to {0}', [fmtWeight(p.to!, u)]),
        ProgressionOutcome.notPerformed => t('Skipped'),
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
