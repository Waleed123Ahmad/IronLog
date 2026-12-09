import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/stats.dart';
import '../logic/units.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'pro_screen.dart';
import '../l10n/l10n.dart';

enum _Metric { e1rm, top, volume }

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  _Metric _metric = _Metric.e1rm;
  int _rangeDays = 90; // 0 = all time

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.unit;
    final ex = s.exercise(widget.exerciseId);
    final all = s.sessionsFor(widget.exerciseId);
    final cutoff = DateTime.now().subtract(Duration(days: _rangeDays));
    final sessions = _rangeDays == 0 ? all : all.where((x) => x.date.isAfter(cutoff)).toList();
    final rec = recordsOf(all);

    double value(ExerciseSession x) => switch (_metric) {
          _Metric.e1rm => x.bestE1rm,
          _Metric.top => x.topWeight,
          _Metric.volume => x.volume,
        };

    return Scaffold(
      appBar: AppBar(title: Text(ex.label, style: display(22))),
      body: all.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(t('Log {0} once and your progress shows up here.', [ex.label]),
                    textAlign: TextAlign.center, style: const TextStyle(color: Palette.mute)),
              ),
            )
          : ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 24),
              children: [
                MonoLabel('${ex.muscleLabel} · ${ex.equipmentLabel}'),
                const SizedBox(height: 12),
                SegmentedButton<_Metric>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: _Metric.e1rm, label: Text(t('Est. max'))),
                    ButtonSegment(value: _Metric.top, label: Text(t('Top set'))),
                    ButtonSegment(value: _Metric.volume, label: Text(t('Volume'))),
                  ],
                  selected: {_metric},
                  onSelectionChanged: (v) => setState(() => _metric = v.first),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final (d, l) in [(30, t('1M')), (90, t('3M')), (180, t('6M')), (365, t('1Y')), (0, t('All'))])
                      ChoiceChip(
                        label: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(l),
                          if (!s.pro && (d == 0 || d > 90)) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.lock_outline, size: 13, color: Palette.mute),
                          ],
                        ]),
                        selected: _rangeDays == d,
                        onSelected: (_) async {
                          if ((d == 0 || d > 90) && !await requirePro(context, ProFeature.charts)) return;
                          setState(() => _rangeDays = d);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(24)),
                  child: sessions.isEmpty
                      ? SizedBox(
                          height: 120,
                          child: Center(
                              child: Text(t('No sessions in this range.'), style: TextStyle(color: Palette.mute))))
                      : TickChart(
                          points: [
                            // An empty-bar session (sets ticked at 0 kg) isn't a strength result,
                            // unless the exercise is bodyweight and every session is 0.
                            for (final x in sessions)
                              if (x.topWeight > 0 || rec.heaviest == 0) TickPoint(x.date, value(x))
                          ],
                          format: (v) => switch (_metric) { _Metric.volume => fmtVolume(v, u), _Metric.e1rm => fmtEst(v, u), _Metric.top => fmtWeight(v, u) },
                        ),
                ),
                const SizedBox(height: 18),
                MonoLabel(t('Personal records'), size: 11),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.2,
                  children: [
                    _RecordTile(t('Est. max'), fmtEst(rec.bestE1rm, u)),
                    _RecordTile(t('Heaviest'), fmtWeight(rec.heaviest, u)),
                    _RecordTile(t('Best session'), fmtVolume(rec.bestSessionVolume, u)),
                    _RecordTile(t('Most reps'), '${rec.mostReps}'),
                  ],
                ),
                const SizedBox(height: 18),
                MonoLabel(t('History'), size: 11),
                const SizedBox(height: 4),
                for (final x in all.reversed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line))),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  x.sets
                                      .map((e) => '${fmtWeight(e.weight, u, withUnit: false)}×${e.reps}')
                                      .join('  '),
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              MonoLabel('${DateFormat('d MMM yy').format(x.date)} · ${x.workoutName}'),
                            ],
                          ),
                        ),
                        Text(fmtEst(x.bestE1rm, u, withUnit: false), style: display(16, color: Palette.mute)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(child: Text(value, style: display(22))),
            Text(label, style: const TextStyle(fontSize: 12, color: Palette.mute)),
          ],
        ),
      );
}
