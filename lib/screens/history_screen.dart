import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'routine_editor_screen.dart';
import '../l10n/l10n.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.history.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(t('History'))),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(t('Finished workouts show up here.\nYou can also import Strong or Hevy history from More.'),
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
              ),
            )
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final w = items[i];
                final showMonth = i == 0 || items[i - 1].start.month != w.start.month;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showMonth)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
                        child: Text(upper(DateFormat.yMMMM().format(w.start)),
                            style: TextStyle(color: accent, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      ),
                    _WorkoutTile(workout: w),
                  ],
                );
              },
            ),
    );
  }
}

class _WorkoutTile extends StatelessWidget {
  const _WorkoutTile({required this.workout});
  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final w = workout;
    final prs = w.exercises.expand((e) => e.sets).where((x) => x.record).length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => WorkoutDetailScreen(workout: w))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text(w.name, style: display(18))),
                  Text(DateFormat.MMMEd().format(w.start), style: const TextStyle(color: Colors.white60)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${fmtDuration(w.duration)} · ${fmtVolume(w.volume, s.unit)} · ${tn(w.doneSetCount, '{0} set', '{0} sets')}${prs > 0 ? ' · ↑ $prs' : ''}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 6),
              for (final e in w.exercises.take(5))
                Text(
                  '${e.sets.length} × ${s.exercise(e.exerciseId).label}',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              if (w.exercises.length > 5)
                Text('+${w.exercises.length - 5} more', style: const TextStyle(color: Colors.white38, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkoutDetailScreen extends StatelessWidget {
  const WorkoutDetailScreen({super.key, required this.workout});
  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final w = workout;
    return Scaffold(
      appBar: AppBar(
        title: Text(w.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'routine') {
                final r = s.routineFromWorkout(w, w.name);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => RoutineEditorScreen(routine: r, isNew: true)));
              }
              if (v == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(t('Delete workout?')),
                    content: Text(t('This removes it from your history and charts.')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Cancel'))),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Delete'))),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  s.deleteWorkout(w);
                  Navigator.of(context).pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'routine', child: Text(t('Save as routine'))),
              PopupMenuItem(value: 'delete', child: Text(t('Delete workout'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(DateFormat.yMMMMEEEEd().add_jm().format(w.start), style: const TextStyle(color: Colors.white60)),
          Text('${fmtDuration(w.duration)} · ${fmtVolume(w.volume, s.unit)} · ${tn(w.doneSetCount, '{0} set', '{0} sets')}',
              style: const TextStyle(color: Colors.white70)),
          if (w.note != null) ...[
            const SizedBox(height: 10),
            Text(w.note!, style: const TextStyle(color: Palette.mint, height: 1.4)),
          ],
          const SizedBox(height: 8),
          for (final e in w.exercises)
            Card(margin: const EdgeInsets.symmetric(vertical: 5),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.exercise(e.exerciseId).label,
                        style: display(17, color: accent)),
                    if (e.group != null) MonoLabel(t('Superset'), color: Palette.mint),
                    const SizedBox(height: 6),
                    for (var i = 0, n = 0; i < e.sets.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                                width: 28,
                                child: Text(
                                    e.sets[i].type == SetType.normal ? '${++n}' : e.sets[i].type.code,
                                    style: TextStyle(
                                        color: e.sets[i].isWorking ? Colors.white54 : Palette.ghost))),
                            Text('${fmtWeight(e.sets[i].weight, s.unit)} × ${e.sets[i].reps}',
                                style: TextStyle(color: e.sets[i].isWorking ? null : Palette.mute)),
                            if (e.sets[i].rpe != null)
                              Text('  @${fmtNum(e.sets[i].rpe!)}', style: mono(11, color: Palette.mint)),
                            if (e.sets[i].record) const Text('  ↑', style: TextStyle(color: Palette.mint)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
