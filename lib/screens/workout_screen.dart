import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../logic/plates.dart';
import '../logic/stats.dart';
import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/plate_view.dart';
import '../widgets/signature.dart';
import 'exercise_picker.dart';
import 'pro_screen.dart';
import 'summary_screen.dart';
import '../l10n/l10n.dart';

String _two(int n) => n.toString().padLeft(2, '0');

class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({super.key});

  Future<bool?> _confirm(
    BuildContext context,
    String title,
    String body,
    String yes, {
    bool danger = false,
  }) => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: display(22)),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Keep going'))),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Palette.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(yes),
        ),
      ],
    ),
  );

  Future<void> _finish(BuildContext context) async {
    final s = context.read<AppState>();
    final w = s.active!;
    final open = w.exercises.fold(0, (t, e) => t + e.sets.where((x) => !x.done).length);
    if (w.doneSetCount == 0) {
      final discard = await _confirm(
        context,
        t('No sets logged'),
        t('Tick at least one working set to save this workout. Discard it?'),
        t('Discard'),
        danger: true,
      );
      if (discard == true && context.mounted) {
        s.discardWorkout();
        Navigator.of(context).pop();
      }
      return;
    }
    if (open > 0 || w.looksForgotten) {
      final notes = [
        if (w.looksForgotten)
          t('It ends at {0}, just after your last set.', [TimeOfDay.fromDateTime(w.lastSetAt!.add(const Duration(minutes: 3))).format(context)]),
        if (open > 0) tn(open, "{0} unticked set won't be saved.", "{0} unticked sets won't be saved."),
      ];
      final ok = await _confirm(context, t('Finish workout?'), notes.join(' '), t('Finish'));
      if (ok != true || !context.mounted) return;
    }
    final summary = s.finishWorkout();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SummaryScreen(summary: summary)));
  }

  Future<void> _discard(BuildContext context) async {
    final ok = await _confirm(
      context,
      t('Discard workout?'),
      t('Everything logged in this workout will be lost.'),
      t('Discard'),
      danger: true,
    );
    if (ok == true && context.mounted) {
      context.read<AppState>().discardWorkout();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final w = s.active;
    if (w == null) return const Scaffold(body: SizedBox());
    final total = w.exercises.fold(0, (t, e) => t + e.sets.length);
    return _KeepAwake(
      enabled: s.settings.keepAwake,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.name, style: display(22)),
              const SizedBox(height: 4),
              Row(
                children: [
                  _Elapsed(start: w.start),
                  Text('  ·  ${t('{0}/{1} SETS', [_two(w.loggedSetCount), _two(total)])}', style: mono(10)),
                ],
              ),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: Palette.mute),
              onSelected: (v) async {
                if (v == 'discard') _discard(context);
                if (v == 'note') {
                  final text = await editNote(
                    context,
                    t('Workout note'),
                    w.note ?? '',
                    hint: t('Slept badly, gym was packed, felt strong...'),
                  );
                  if (text != null && context.mounted) context.read<AppState>().setWorkoutNote(w, text);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'note',
                  child: Text(w.note == null ? t('Add workout note') : t('Edit workout note')),
                ),
                PopupMenuItem(value: 'discard', child: Text(t('Discard workout'))),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Palette.lime,
                  side: BorderSide(color: Palette.lime, width: 1.5),
                  minimumSize: const Size(84, 40),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _finish(context),
                child: Text(t('Finish')),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            ListView.builder(
              padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 0, 130),
              itemCount: w.exercises.length + 1,
              itemBuilder: (context, i) {
                if (i == w.exercises.length) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final id = await pickExercise(context);
                        if (id != null && context.mounted) {
                          context.read<AppState>().addExerciseToActive(id);
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: Text(t('Add exercise')),
                    ),
                  );
                }
                final (a, b) = groupRun<WorkoutExercise>(w.exercises, i, (e) => e.group);
                String? superset;
                if (b - a > 1) {
                  // Letter by order of supersets in the workout: A, B, C...
                  var letter = 0;
                  for (var k = 0; k < a; k++) {
                    final g = w.exercises[k].group;
                    if (g != null && (k == 0 || w.exercises[k - 1].group != g)) letter++;
                  }
                  superset = t('Superset {0} · {1}/{2}', [String.fromCharCode(65 + letter % 26), i - a + 1, b - a]);
                }
                return _ExerciseCard(
                  key: ObjectKey(w.exercises[i]),
                  exIndex: i,
                  superset: superset,
                  linkedBelow: superset != null && i + 1 < b,
                );
              },
            ),
            if (s.restEndsAt != null) const PositionedDirectional(start: 0, top: 0, bottom: 0, child: _EdgeTimer()),
          ],
        ),
        bottomNavigationBar: s.restEndsAt == null ? null : const _RestBar(),
      ),
    );
  }
}

/// Keeps the screen on while a workout is open (so the timer stays visible).
class _KeepAwake extends StatefulWidget {
  const _KeepAwake({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;
  @override
  State<_KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<_KeepAwake> {
  void _apply() {
    WakelockPlus.toggle(enable: widget.enabled).catchError((_) {});
  }

  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didUpdateWidget(_KeepAwake old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _apply();
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Re-builds its child every [period] (for clocks and timers).
class _Ticker extends StatefulWidget {
  const _Ticker({required this.period, required this.builder});
  final Duration period;
  final WidgetBuilder builder;
  @override
  State<_Ticker> createState() => _TickerState();
}

class _TickerState extends State<_Ticker> {
  late final Timer _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(widget.period, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

class _Elapsed extends StatelessWidget {
  const _Elapsed({required this.start});
  final DateTime start;
  @override
  Widget build(BuildContext context) => _Ticker(
    period: const Duration(seconds: 1),
    builder: (_) {
      final d = DateTime.now().difference(start);
      return Text(
        '${_two(d.inHours)}:${_two(d.inMinutes.remainder(60))}:${_two(d.inSeconds.remainder(60))}',
        style: mono(10),
      );
    },
  );
}

({int secs, double frac}) _restLeft(AppState s) {
  final end = s.restEndsAt;
  if (end == null) return (secs: 0, frac: 0);
  final ms = end.difference(DateTime.now()).inMilliseconds;
  final secs = ms <= 0 ? 0 : (ms / 1000).ceil();
  final frac = s.restTotalSec == 0 ? 0.0 : (ms / 1000 / s.restTotalSec).clamp(0.0, 1.0);
  return (secs: secs, frac: frac);
}

/// Lime bar along the left screen edge that drains as rest runs out —
/// readable from the bench without looking for a number.
class _EdgeTimer extends StatelessWidget {
  const _EdgeTimer();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return _Ticker(
      period: const Duration(milliseconds: 100),
      builder: (_) {
        final r = _restLeft(s);
        return LayoutBuilder(
          builder: (_, c) => Container(
            width: 5,
            color: Palette.card,
            alignment: Alignment.bottomCenter,
            child: Container(width: 5, height: c.maxHeight * r.frac, color: Palette.lime),
          ),
        );
      },
    );
  }
}

class _RestBar extends StatelessWidget {
  const _RestBar();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      child: Container(
        margin: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 10),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Palette.line),
        ),
        child: _Ticker(
          period: const Duration(milliseconds: 250),
          builder: (_) {
            final r = _restLeft(s);
            return Row(
              children: [
                PlateRing(progress: r.frac, size: 44),
                const SizedBox(width: 12),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MonoLabel(t('Rest')),
                    Text(fmtDuration(Duration(seconds: r.secs)), style: display(28)),
                  ],
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => s.adjustRest(-15),
                  child: Text('−15', style: mono(12, color: Palette.mute)),
                ),
                TextButton(
                  onPressed: () => s.adjustRest(15),
                  child: Text('+15', style: mono(12, color: Palette.mute)),
                ),
                TextButton(onPressed: s.skipRest, child: Text(t('Skip'))),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({super.key, required this.exIndex, this.superset, this.linkedBelow = false});
  final int exIndex;

  /// "Superset A · 1/2" when part of a superset.
  final String? superset;

  /// Joined to the next card (draws the link between them).
  final bool linkedBelow;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final we = s.active!.exercises[exIndex];
    final ex = s.exercise(we.exerciseId);
    final last = s.lastSession(we.exerciseId);
    final routine = s.routines.where((r) => r.id == s.active!.routineId).firstOrNull;
    final re = routine?.exercises.where((e) => e.exerciseId == we.exerciseId).firstOrNull;
    final programmed = routine != null && routine.autoProgress && re?.workingWeight != null;
    final working = we.sets.where((x) => x.isWorking).toList();
    final done = working.where((x) => x.done).length;
    final note = s.exerciseNotes[we.exerciseId];
    final list = s.active!.exercises;
    final hasNext = exIndex + 1 < list.length;
    final joinedNext = hasNext && we.group != null && list[exIndex + 1].group == we.group;
    final records = we.sets.where((x) => x.record).toList();
    final bestRecord = records.isEmpty
        ? null
        : records.map((x) => e1rm(x.weight, x.reps)).reduce((a, b) => a > b ? a : b);

    final card = Card(
      margin: EdgeInsetsDirectional.fromSTEB(12, 5, 12, linkedBelow ? 0 : 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: superset == null ? BorderSide.none : BorderSide(color: Palette.limeGhost, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (superset != null) ...[MonoLabel(superset!, color: Palette.lime), const SizedBox(height: 4)],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(ex.label, style: display(20))),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${_two(done)}/${_two(working.length)}',
                    style: mono(12, color: done == working.length && done > 0 ? Palette.lime : Palette.mute),
                  ),
                ),
                SizedBox(
                  width: 36,
                  height: 32,
                  child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert, size: 18, color: Palette.mute),
                    onSelected: (v) async {
                      final st = context.read<AppState>();
                      if (v == 'remove') st.removeExerciseFromActive(exIndex);
                      if (v == 'warmup') {
                        final n = st.addWarmups(exIndex);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                n == 0
                                    ? t('Set a working weight first, then add warm-ups.')
                                    : tn(n, 'Added {0} warm-up set.', 'Added {0} warm-up sets.'),
                              ),
                            ),
                          );
                        }
                      }
                      if (v == 'note' && context.mounted) {
                        final text = await editNote(
                          context,
                          ex.label,
                          note ?? '',
                          hint: t('Seat at 4, grip just outside the rings...'),
                        );
                        if (text != null) st.setExerciseNote(we.exerciseId, text);
                      }
                      if (v == 'superset') st.supersetWithNext(exIndex);
                      if (v == 'unsuperset') st.leaveSuperset(exIndex);
                      if (v == 'rest' && context.mounted) {
                        final sec = await _pickRest(context, we.restSec);
                        if (sec != null) {
                          we.restSec = sec;
                          st.changed();
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'warmup', child: Text(t('Add warm-up sets'))),
                      PopupMenuItem(value: 'note', child: Text(note == null ? t('Add note') : t('Edit note'))),
                      if (hasNext && !joinedNext)
                        PopupMenuItem(value: 'superset', child: Text(t('Superset with next exercise'))),
                      if (we.group != null)
                        PopupMenuItem(value: 'unsuperset', child: Text(t('Remove from superset'))),
                      PopupMenuItem(
                        value: 'rest',
                        child: Text(t('Rest timer · {0}', [fmtDuration(Duration(seconds: we.restSec))])),
                      ),
                      PopupMenuItem(value: 'remove', child: Text(t('Remove exercise'))),
                    ],
                  ),
                ),
              ],
            ),
            if (note != null)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  final text = await editNote(context, ex.label, note, hint: '');
                  if (text != null && context.mounted) {
                    context.read<AppState>().setExerciseNote(we.exerciseId, text);
                  }
                },
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 2, bottom: 4, end: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(Icons.sticky_note_2_outlined, size: 14, color: Palette.mint),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          note,
                          style: const TextStyle(color: Palette.mint, fontSize: 13, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 4),
            if (programmed)
              MonoLabel(
                t('Program · {0}×{1} @ {2}', [re!.sets, re.reps, fmtWeight(re.workingWeight!, s.unit)]),
                color: Palette.mint,
              ),
            if (last != null)
              MonoLabel(
                t('Last · {0}', [last.sets.map((x) => '${fmtWeight(x.weight, s.unit, withUnit: false)}×${x.reps}').join(' · ')]),
              )
            else
              MonoLabel(t('First time · no history yet')),
            const SizedBox(height: 10),
            if (we.sets.isNotEmpty) _SetHeader(unit: s.unit),
            for (var i = 0, n = 0; i < we.sets.length; i++)
              _SetRow(
                key: ObjectKey(we.sets[i]),
                exIndex: exIndex,
                setIndex: i,
                // Working sets are numbered and ghosted against last time's
                // working sets; warm-ups get neither.
                number: we.sets[i].isWorking ? ++n : 0,
                barbell: ex.equipment == 'Barbell',
                ghost: !we.sets[i].isWorking || last == null || last.sets.isEmpty
                    ? null
                    : last.sets[n - 1 < last.sets.length ? n - 1 : last.sets.length - 1],
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 6, 0),
              child: SegmentBar(done: done, total: working.length),
            ),
            Row(
              children: [
                if (bestRecord != null)
                  Expanded(
                    child: Text(
                      t('↑ RECORD · EST. MAX {0}', [fmtEst(bestRecord, s.unit, withUnit: false)]),
                      style: mono(10, color: Palette.mint),
                    ),
                  )
                else
                  const Spacer(),
                TextButton.icon(
                  onPressed: () => context.read<AppState>().addSet(exIndex),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(t('Set')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!linkedBelow) return card;
    // A short lime link joins superset cards.
    return Column(
      children: [
        card,
        Container(width: 2, height: 10, color: Palette.limeGhost),
      ],
    );
  }
}

/// Edit a note in a dialog. Returns the new text (empty to delete) or null.
Future<String?> editNote(BuildContext context, String title, String initial, {String hint = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: display(22)),
      content: TextField(
        controller: c,
        autofocus: true,
        minLines: 2,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        if (initial.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.pop(ctx, ''),
            child: Text(t('Delete'), style: TextStyle(color: Palette.danger)),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(t('Save'))),
      ],
    ),
  );
}

/// Set kind and effort, opened from the set number.
Future<void> _setOptions(BuildContext context, int exIndex, int setIndex) => showModalBottomSheet(
  context: context,
  builder: (ctx) => SafeArea(
    child: Consumer<AppState>(
      builder: (ctx, s, _) {
        final sets = s.active?.exercises[exIndex].sets;
        if (sets == null || setIndex >= sets.length) return const SizedBox.shrink();
        final set = sets[setIndex];
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonoLabel(t('Kind of set'), size: 11),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in SetType.values)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: set.type == t,
                      onSelected: (_) => s.setSetType(exIndex, setIndex, t),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(switch (set.type) {
                SetType.warmup => t('Warm-ups never count towards records, volume or progression.'),
                SetType.drop => t('A lighter set straight after the one before.'),
                SetType.failure => t('Taken until no more reps were possible.'),
                SetType.normal => t('Counts towards records, volume and progression.'),
              }, style: const TextStyle(color: Palette.mute, fontSize: 13)),
              const SizedBox(height: 18),
              Row(
                children: [
                  MonoLabel(t('Effort (RPE)'), size: 11),
                  const Spacer(),
                  if (set.rpe != null) MonoLabel(rpeLabel(set.rpe!), color: Palette.mint),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('—'),
                    selected: set.rpe == null,
                    onSelected: (_) => s.setRpe(exIndex, setIndex, null),
                  ),
                  for (var r = 6.0; r <= 10; r += 0.5)
                    ChoiceChip(
                      label: Text(r == r.roundToDouble() ? '${r.round()}' : '$r'),
                      selected: set.rpe == r,
                      onSelected: (_) => s.setRpe(exIndex, setIndex, r),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                t('10 = nothing left. 8 = two more reps were in the tank.'),
                style: TextStyle(color: Palette.mute, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  s.removeSet(exIndex, setIndex);
                },
                icon: const Icon(Icons.delete_outline, color: Palette.danger),
                label: Text(t('Remove set'), style: TextStyle(color: Palette.danger)),
              ),
            ],
          ),
        );
      },
    ),
  ),
);

Future<int?> _pickRest(BuildContext context, int current) => showModalBottomSheet<int>(
  context: context,
  builder: (c) => SafeArea(
    child: Wrap(
      children: [
        for (final sec in [0, 30, 45, 60, 90, 120, 150, 180, 240, 300])
          ListTile(
            title: Text(sec == 0 ? t('Off') : fmtDuration(Duration(seconds: sec))),
            trailing: sec == current ? Icon(Icons.check, color: Palette.lime) : null,
            onTap: () => Navigator.pop(c, sec),
          ),
      ],
    ),
  ),
);

class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.exIndex,
    required this.setIndex,
    required this.number,
    required this.barbell,
    this.ghost,
  });
  final int exIndex;
  final int setIndex;

  /// Working-set number (1-based); 0 for warm-ups.
  final int number;
  final bool barbell;
  final SetLog? ghost;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final set = s.active!.exercises[exIndex].sets[setIndex];
    final u = s.unit;
    final display0 = toDisplay(set.weight, u);

    void setWeight(double v) {
      set.weight = fromDisplay(v < 0 ? 0 : v, u);
      s.changed();
    }

    void tick() {
      HapticFeedback.mediumImpact();
      final fb = context.read<AppState>().toggleSet(exIndex, setIndex);
      if (fb != null && fb.record) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: Palette.mint,
              duration: const Duration(seconds: 3),
              content: Text(
                t('↑ NEW RECORD · EST. MAX {0}', [upper(fmtEst(fb.e1rm, u))]),
                style: mono(12, color: Palette.bg, weight: FontWeight.w800),
              ),
            ),
          );
      }
    }

    return Dismissible(
      key: ObjectKey(set),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: const Icon(Icons.delete_outline, color: Palette.danger),
      ),
      onDismissed: (_) => context.read<AppState>().removeSet(exIndex, setIndex),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 6, end: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: t('Set options'),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _setOptions(context, exIndex, setIndex),
                    child: SizedBox(
                      width: 30,
                      height: 52,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 22,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: set.done
                                  ? (set.isWorking ? Palette.lime : Palette.ghost)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: set.type == SetType.normal || set.done
                                  ? null
                                  : Border.all(color: set.isWorking ? Palette.mint : Palette.ghost),
                            ),
                            child: Text(
                              set.type == SetType.normal ? '$number' : set.type.code,
                              style: mono(
                                10,
                                color: set.done
                                    ? Palette.bg
                                    : set.type == SetType.normal
                                    ? Palette.mute
                                    : set.isWorking
                                    ? Palette.mint
                                    : Palette.mute,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (set.rpe != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text('@${fmtNum(set.rpe!)}', style: mono(9, color: Palette.mint)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: 11,
                  child: _Cell(
                    logged: set.done,
                    value: fmtNum(display0),
                    ghost: ghost == null ? null : fmtWeight(ghost!.weight, u, withUnit: false),
                    onMinus: () => setWeight(display0 - weightStep(u)),
                    onPlus: () => setWeight(display0 + weightStep(u)),
                    onTap: () => showWeightSheet(context, set.weight, (kg) {
                      set.weight = kg;
                      s.changed();
                    }),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 9,
                  child: _Cell(
                    logged: set.done,
                    value: '${set.reps}',
                    ghost: ghost == null ? null : '${ghost!.reps}',
                    onMinus: () {
                      if (set.reps > 0) set.reps--;
                      s.changed();
                    },
                    onPlus: () {
                      set.reps++;
                      s.changed();
                    },
                    onTap: () async {
                      final v = await _askNumber(context, t('Reps'), '${set.reps}');
                      if (v != null) {
                        set.reps = v.round();
                        s.changed();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  label: set.done ? t('Undo set') : t('Log set'),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: tick,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 50,
                      height: 52,
                      decoration: BoxDecoration(
                        color: set.done ? Palette.lime : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: set.done ? Palette.lime : Palette.ghost, width: 1.5),
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 26,
                        color: set.done ? Palette.bg : Palette.ghost,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Plates for barbell warm-ups (Pro), so loading up is one glance.
            if (!set.isWorking && barbell && s.pro && set.weight > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 3, end: 56),
                child: _platesCaption(s, set.weight),
              ),
          ],
        ),
      ),
    );
  }
}

Widget _platesCaption(AppState s, double kg) {
  final u = s.unit;
  final bar = u == Unit.kg ? s.settings.barKg : s.settings.barLb;
  final r = calcPlates(toDisplay(kg, u), bar, u == Unit.kg ? s.settings.platesKg : s.settings.platesLb);
  final text = r.perSide.isEmpty ? t('EMPTY BAR') : t('PER SIDE · {0}', [r.perSide.map(fmtNum).join(' + ')]);
  return Text(text, style: mono(9));
}

/// Column labels over the set rows, lined up with [_SetRow]'s cells, so
/// it's obvious which number is the load and which is the reps.
class _SetHeader extends StatelessWidget {
  const _SetHeader({required this.unit});
  final Unit unit;

  @override
  Widget build(BuildContext context) {
    Widget label(String t) => Text(t, textAlign: TextAlign.center, style: mono(10, weight: FontWeight.w700));
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6, end: 6),
      child: Row(
        children: [
          SizedBox(width: 30, child: label(t('SET'))),
          const SizedBox(width: 2),
          Expanded(flex: 11, child: label(unit == Unit.kg ? t('KG') : t('LB'))),
          const SizedBox(width: 6),
          Expanded(flex: 9, child: label(t('REPS'))),
          const SizedBox(width: 6),
          SizedBox(width: 50, child: label(t('DONE'))),
        ],
      ),
    );
  }
}

/// Weight or reps cell: today's value over last time's ghost digits,
/// with small −/+ nudges on the edges. Tap the number to type it.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.logged,
    required this.value,
    required this.ghost,
    required this.onMinus,
    required this.onPlus,
    required this.onTap,
  });
  final bool logged;
  final String value;
  final String? ghost;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget nudge(IconData icon, VoidCallback f) => InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: f,
      child: SizedBox(width: 26, height: 52, child: Icon(icon, size: 16, color: Palette.mute)),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 52,
      decoration: BoxDecoration(
        color: logged ? Palette.limeSoft : Palette.field,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          nudge(Icons.remove, onMinus),
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: GhostNumber(value: value, ghost: ghost, logged: logged),
              ),
            ),
          ),
          nudge(Icons.add, onPlus),
        ],
      ),
    );
  }
}

Future<double?> _askNumber(BuildContext context, String title, String initial) async {
  final c = TextEditingController(text: initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: display(22)),
      content: TextField(
        controller: c,
        autofocus: true,
        style: display(28),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onSubmitted: (v) => Navigator.pop(ctx, double.tryParse(v.replaceAll(',', '.'))),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, double.tryParse(c.text.replaceAll(',', '.'))),
          child: Text(t('Save')),
        ),
      ],
    ),
  );
}

/// Edit a weight and see the plates for it in one sheet.
Future<void> showWeightSheet(BuildContext context, double kg, void Function(double kg) onSave) {
  final u = context.read<AppState>().unit;
  final c = TextEditingController(text: fmtNum(toDisplay(kg, u)));
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
      child: StatefulBuilder(
        builder: (ctx, setSt) {
          final v = double.tryParse(c.text.replaceAll(',', '.')) ?? 0;
          void save() {
            onSave(fromDisplay(v, u));
            Navigator.pop(ctx);
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: display(34),
                decoration: InputDecoration(suffixText: u.name, labelText: t('Weight')),
                onChanged: (_) => setSt(() {}),
                onSubmitted: (_) => save(),
              ),
              const SizedBox(height: 16),
              if (context.read<AppState>().pro)
                PlateView(target: v)
              else
                TextButton.icon(
                  onPressed: () => requirePro(context, ProFeature.plates),
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: Text(t('See plates per side with Pro')),
                ),
              const SizedBox(height: 16),
              FilledButton(onPressed: save, child: Text(t('Save'))),
            ],
          );
        },
      ),
    ),
  );
}
