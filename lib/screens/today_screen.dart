import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/stats.dart';
import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../services/rest_alerts.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'exercise_detail_screen.dart';
import 'programs_screen.dart';
import 'routine_editor_screen.dart';
import 'workout_screen.dart';
import '../l10n/l10n.dart';

/// ISO 8601 week number (weeks start Monday; week 1 holds the first Thursday).
int isoWeek(DateTime d) {
  final day = DateTime.utc(d.year, d.month, d.day);
  final thursday = day.add(Duration(days: 4 - d.weekday));
  final jan1 = DateTime.utc(thursday.year, 1, 1);
  return thursday.difference(jan1).inDays ~/ 7 + 1;
}

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  static void start(BuildContext context, [Routine? r]) {
    final s = context.read<AppState>();
    if (s.active == null) s.startWorkout(r);
    // Ask for notifications the first time it matters: the rest alert.
    RestAlerts.instance.requestPermission();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WorkoutScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = s.todaysRoutine;
    final now = DateTime.now();
    final week = isoWeek(now);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MonoLabel(t('{0} · WK {1}', [DateFormat('EEE dd.MM').format(now), week])),
                  const SizedBox(height: 6),
                  if (s.active != null) ...[
                    Text(s.active!.name, style: display(34)),
                    Text(t('in progress.'), style: display(34, color: Palette.lime)),
                  ] else if (today != null) ...[
                    Text(today.name, style: display(34)),
                    Text(t('is next.'), style: display(34, color: Palette.lime)),
                  ] else ...[
                    Text(t('Ready when'), style: display(34)),
                    Text(t('you are.'), style: display(34, color: Palette.lime)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _StatsRow(),
            const _HeadlineChart(),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 22, 8, 6),
              child: Row(
                children: [
                  MonoLabel(t('Routines'), size: 11),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const ProgramsScreen())),
                    child: Text(t('Programs')),
                  ),
                  IconButton(
                    tooltip: t('New routine'),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const RoutineEditorScreen())),
                    icon: Icon(Icons.add, color: Palette.lime),
                  ),
                ],
              ),
            ),
            if (s.routines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(t('Create a routine or add a program to get a plan for each day.'),
                    style: TextStyle(color: Palette.mute)),
              ),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorder: s.reorderRoutines,
              children: [
                for (var i = 0; i < s.routines.length; i++)
                  _RoutineTile(
                    key: ValueKey(s.routines[i].id),
                    index: i,
                    routine: s.routines[i],
                    isNext: s.routines[i].id == today?.id,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
              child: OutlinedButton.icon(
                onPressed: s.active == null ? () => start(context) : null,
                icon: const Icon(Icons.add),
                label: Text(t('Empty workout')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton(
            onPressed: () => start(context, s.active == null ? today : null),
            child: Row(
              children: [
                Text(
                  s.active != null
                      ? t('Resume {0}', [s.active!.name])
                      : today != null
                          ? t('Start {0}', [today.name])
                          : t('Start workout'),
                  style: display(19, color: Palette.bg),
                ),
                const Spacer(),
                if (s.active == null && today != null)
                  Text(tn(today.exercises.length, '{0} lift →', '{0} lifts →'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                if (s.active != null) const Icon(Icons.arrow_forward),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final goal = s.settings.weeklyGoal;
    final done = s.workoutsThisWeek;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  children: [
                    PlateRing(progress: goal == 0 ? 0 : done / goal, size: 104, label: t('WEEK')),
                    const SizedBox(height: 8),
                    Text(t('{0} of {1}', [done, goal]), style: display(20)),
                    Text(t('sessions'), style: TextStyle(fontSize: 12, color: Palette.mute)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: _Tile(
                      label: t('Records'),
                      value: '${s.recordsThisMonth}',
                      foot: t('this month'),
                      footColor: Palette.mint,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _Tile(
                      label: t('Streak'),
                      value: tn(s.streakWeeks, '{0} wk', '{0} wks'),
                      lime: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, this.foot, this.footColor, this.lime = false});
  final String label;
  final String value;
  final String? foot;
  final Color? footColor;
  final bool lime;

  @override
  Widget build(BuildContext context) {
    final fg = lime ? Palette.bg : Palette.ink;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: lime ? Palette.lime : Palette.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: lime ? Palette.bg : Palette.mute)),
          FittedBox(child: Text(value, style: display(28, color: fg))),
          if (foot != null) Text(foot!, style: TextStyle(fontSize: 12, color: footColor)),
        ],
      ),
    );
  }
}

/// Estimated max of your most-trained lift, with last month's value as a ghost.
class _HeadlineChart extends StatelessWidget {
  const _HeadlineChart();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final id = s.headlineExercise;
    if (id == null) return const SizedBox.shrink();
    final sessions = s.sessionsFor(id).where((x) => x.topWeight > 0).toList();
    final recent = sessions.length > 16 ? sessions.sublist(sessions.length - 16) : sessions;
    final current = recordsOf(sessions).bestE1rm;
    final monthAgo = DateTime.now().subtract(const Duration(days: 90));
    final before = recordsOf(sessions.where((x) => x.date.isBefore(monthAgo))).bestE1rm;
    final gain = before > 0 ? current - before : 0.0;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 0),
      child: Material(
        color: Palette.card,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: id))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(t('{0} · est. max', [s.exercise(id).label]),
                          style: TextStyle(fontSize: 12, color: Palette.mute), overflow: TextOverflow.ellipsis),
                    ),
                    MonoLabel(t('3 mo')),
                  ],
                ),
                const SizedBox(height: 2),
                Stack(
                  children: [
                    if (before > 0)
                      PositionedDirectional(
                        end: 0,
                        top: -4,
                        child: Text(fmtEst(before, s.unit, withUnit: false),
                            style: ghostStyle(46, Palette.ghost)),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(fmtEst(current, s.unit, withUnit: false), style: display(32)),
                        Text(' ${s.unit.name}', style: TextStyle(color: Palette.mute)),
                      ],
                    ),
                  ],
                ),
                if (gain > 0)
                  Text('+${fmtEst(gain, s.unit)} in 3 months',
                      style: TextStyle(fontSize: 12, color: Palette.lime)),
                const SizedBox(height: 12),
                TickSpark(values: [for (final x in recent) x.bestE1rm]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoutineTile extends StatelessWidget {
  const _RoutineTile({super.key, required this.index, required this.routine, required this.isNext});
  final int index;
  final Routine routine;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final last = s.lastWorkoutOfRoutine(routine.id);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => RoutineEditorScreen(routine: routine))),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 12, 10, 12),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.drag_indicator, color: Palette.ghost, size: 20),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(routine.name, style: display(18), overflow: TextOverflow.ellipsis)),
                        if (isNext) ...[
                          const SizedBox(width: 8),
                          MonoLabel(t('Next'), color: Palette.lime),
                        ],
                        if (routine.autoProgress) ...[
                          const SizedBox(width: 8),
                          MonoLabel(t('Auto ↑'), color: Palette.mint),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    MonoLabel(
                      '${tn(routine.exercises.length, '{0} lift', '{0} lifts')}${last != null ? t(' · last {0}', [DateFormat('d MMM').format(last.start)]) : ''}',
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: t('Start {0}', [routine.name]),
                onPressed: s.active == null ? () => TodayScreen.start(context, routine) : null,
                icon: Icon(Icons.play_arrow_rounded, color: Palette.lime, size: 30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
