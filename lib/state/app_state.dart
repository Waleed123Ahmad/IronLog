import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, AppLifecycleState;

import '../data/exercise_library.dart';
import '../data/storage.dart';
import '../data/templates.dart';
import '../logic/importers.dart';
import '../logic/progression.dart';
import '../logic/stats.dart';
import '../logic/units.dart';
import '../logic/warmups.dart';
import '../models.dart';
import '../l10n/l10n.dart';

/// What the app tells the lifter after they tick a set.
class SetFeedback {
  final bool record;
  final double e1rm;
  SetFeedback(this.record, this.e1rm);
}

class WorkoutSummary {
  final Workout workout;
  final List<String> records; // human readable lines
  final Workout? previousSameRoutine;
  final double weekVolume;
  final double lastWeekVolume;
  final List<ProgressionChange> progression;
  WorkoutSummary(this.workout, this.records, this.previousSameRoutine,
      this.weekVolume, this.lastWeekVolume, this.progression);
}

/// Demo tools (sample history, free Pro) for debug builds and for store
/// screenshot builds made with `--dart-define=IRONLOG_DEMO=true`. Store
/// builds never set it.
const kDemoTools = kDebugMode || bool.fromEnvironment('IRONLOG_DEMO');

class AppState extends ChangeNotifier {
  AppState(this._store);

  final JsonStore _store;
  bool loaded = false;

  /// Hooks for platform services (lock-screen rest alert). Left null in tests.
  void Function(Duration after, String body)? onRestScheduled;
  void Function()? onRestCancelled;

  Settings settings = Settings();
  final List<Exercise> customExercises = [];
  final List<Routine> routines = [];
  final List<Workout> history = []; // finished, oldest first
  Workout? active;

  /// Set when a program is added so its first workout is "next".
  String? nextRoutineId;

  /// IronLog Pro (one-time unlock).
  bool pro = false;

  /// Called after a workout is saved (used for automatic backups).
  void Function()? onWorkoutSaved;

  // Rest timer
  DateTime? restEndsAt;
  int restTotalSec = 0;
  Timer? _restTimer;

  /// The set whose tick started the running rest, so un-ticking or deleting
  /// that set can cancel it.
  SetLog? _restFor;

  late Map<String, Exercise> _exerciseIndex;

  /// Notes that stay with an exercise across workouts ("seat at 4").
  final Map<String, String> exerciseNotes = {};

  Unit get unit => settings.unit;

  // ---------------------------------------------------------------- loading

  Future<void> load() async {
    String? raw;
    try {
      raw = await _store.read();
    } catch (e) {
      debugPrint('IronLog: could not read data: $e');
    }
    if (raw != null && raw.isNotEmpty) {
      _fromJson(jsonDecode(raw));
    } else {
      routines.addAll(starterRoutines());
    }
    _reindex();
    loaded = true;
    notifyListeners();
    if (raw == null) _save();
  }

  void _fromJson(Map<String, dynamic> j) {
    settings = Settings.fromJson(j['settings'] ?? {});
    customExercises
      ..clear()
      ..addAll((j['exercises'] as List? ?? []).map((e) => Exercise.fromJson(e)));
    routines
      ..clear()
      ..addAll((j['routines'] as List? ?? []).map((e) => Routine.fromJson(e)));
    history
      ..clear()
      ..addAll((j['history'] as List? ?? []).map((e) => Workout.fromJson(e)));
    history.sort((a, b) => a.start.compareTo(b.start));
    active = j['active'] == null ? null : Workout.fromJson(j['active']);
    nextRoutineId = j['next'];
    exerciseNotes
      ..clear()
      ..addAll({for (final e in (j['notes'] as Map? ?? {}).entries) '${e.key}': '${e.value}'});
    pro = j['pro'] == true || pro; // a store unlock may land before load finishes
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'settings': settings.toJson(),
        'exercises': customExercises.map((e) => e.toJson()).toList(),
        'routines': routines.map((e) => e.toJson()).toList(),
        'history': history.map((e) => e.toJson()).toList(),
        if (active != null) 'active': active!.toJson(),
        if (nextRoutineId != null) 'next': nextRoutineId,
        if (exerciseNotes.isNotEmpty) 'notes': exerciseNotes,
        if (pro) 'pro': true,
      };

  Future<void>? _pendingSave;
  bool _saveQueued = false;

  /// Coalesces bursts of changes (e.g. tapping +/-) into one write.
  void _save() {
    if (_pendingSave != null) {
      _saveQueued = true;
      return;
    }
    _pendingSave = Future.delayed(const Duration(milliseconds: 300), () async {
      try {
        await _store.write(jsonEncode(toJson()));
      } catch (e) {
        debugPrint('IronLog: save failed: $e');
      }
      _pendingSave = null;
      if (_saveQueued) {
        _saveQueued = false;
        _save();
      }
    });
  }

  /// Notify listeners and persist.
  void changed() {
    notifyListeners();
    _save();
  }

  // -------------------------------------------------------------- exercises

  void _reindex() {
    _exerciseIndex = {
      for (final e in bundledExercises) e.id: e,
      for (final e in customExercises) e.id: e,
    };
  }

  List<Exercise> get allExercises => _exerciseIndex.values.toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  Exercise exercise(String id) =>
      _exerciseIndex[id] ??
      Exercise(id: id, name: id, muscle: 'Other', equipment: 'Other');

  Exercise addCustomExercise(String name, String muscle, String equipment) {
    final ex = Exercise(
        id: 'custom-${newId()}',
        name: name.trim(),
        muscle: muscle,
        equipment: equipment,
        custom: true);
    customExercises.add(ex);
    _reindex();
    changed();
    return ex;
  }

  /// Finds an exercise by name (case-insensitive) or creates a custom one.
  String resolveExerciseName(String name) {
    final n = name.trim();
    final lower = n.toLowerCase();
    for (final e in _exerciseIndex.values) {
      if (e.name.toLowerCase() == lower) return e.id;
    }
    final slug = slugify(n);
    if (_exerciseIndex.containsKey(slug)) return slug;
    final ex = Exercise(
        id: 'custom-$slug', name: n, muscle: 'Other', equipment: 'Other', custom: true);
    customExercises.add(ex);
    _exerciseIndex[ex.id] = ex;
    return ex.id;
  }

  // ---------------------------------------------------------------- history

  /// Most recent finished session of an exercise (only completed sets).
  ///
  /// A session ticked at 0 kg is skipped when the exercise has a weighted
  /// session before it, so a slip doesn't wipe out the real "last time".
  /// Bodyweight exercises (never loaded) still return their latest session.
  ExerciseSession? lastSession(String exerciseId) {
    ExerciseSession? unloaded;
    for (var i = history.length - 1; i >= 0; i--) {
      final w = history[i];
      for (final e in w.exercises) {
        if (e.exerciseId == exerciseId && e.doneSets.isNotEmpty) {
          final x = ExerciseSession(w.start, w.name, e.doneSets.toList());
          if (x.topWeight > 0) return x;
          unloaded ??= x;
        }
      }
    }
    return unloaded;
  }

  List<ExerciseSession> sessionsFor(String exerciseId) => [
        for (final w in history)
          for (final e in w.exercises)
            if (e.exerciseId == exerciseId && e.doneSets.isNotEmpty)
              ExerciseSession(w.start, w.name, e.doneSets.toList()),
      ];

  Set<String> get usedExerciseIds =>
      {for (final w in history) for (final e in w.exercises) e.exerciseId};

  /// The routine after the one most recently performed (rotation).
  Routine? get todaysRoutine {
    if (routines.isEmpty) return null;
    final pinned = routines.where((r) => r.id == nextRoutineId).firstOrNull;
    if (pinned != null) return pinned;
    for (var i = history.length - 1; i >= 0; i--) {
      final rid = history[i].routineId;
      if (rid == null) continue;
      final idx = routines.indexWhere((r) => r.id == rid);
      if (idx >= 0) return routines[(idx + 1) % routines.length];
    }
    return routines.first;
  }

  Workout? lastWorkoutOfRoutine(String routineId) {
    for (var i = history.length - 1; i >= 0; i--) {
      if (history[i].routineId == routineId) return history[i];
    }
    return null;
  }

  /// Monday 00:00 of [d]'s week. Built from calendar fields, not by subtracting
  /// days, so a daylight-saving change can't shift it to 23:00 or 01:00.
  static DateTime weekStart(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

  int get workoutsThisWeek {
    final start = weekStart(DateTime.now());
    return history.where((w) => !w.start.isBefore(start)).length;
  }

  /// Consecutive weeks (ending this week or last week) with at least one workout.
  int get streakWeeks {
    if (history.isEmpty) return 0;
    final weeks = {for (final w in history) weekStart(w.start)};
    var cursor = weekStart(DateTime.now());
    if (!weeks.contains(cursor)) cursor = cursor.subtract(const Duration(days: 7));
    var n = 0;
    while (weeks.contains(cursor)) {
      n++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
    }
    return n;
  }

  int get recordsThisMonth {
    final now = DateTime.now();
    return history
        .where((w) => w.start.year == now.year && w.start.month == now.month)
        .expand((w) => w.exercises)
        .expand((e) => e.sets)
        .where((s) => s.record)
        .length;
  }

  /// The trained exercise with the most sessions (for the home chart).
  String? get headlineExercise {
    final counts = <String, int>{};
    for (final w in history) {
      for (final e in w.exercises) {
        if (e.sets.any((s) => s.weight > 0)) counts[e.exerciseId] = (counts[e.exerciseId] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return null;
    return (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// Completed working sets per muscle group between [from] and [to].
  Map<String, int> setsPerMuscle(DateTime from, DateTime to) {
    final out = <String, int>{};
    for (final w in history) {
      if (w.start.isBefore(from) || !w.start.isBefore(to)) continue;
      for (final e in w.exercises) {
        final n = e.doneSets.length;
        if (n == 0) continue;
        final m = exercise(e.exerciseId).muscle;
        out[m] = (out[m] ?? 0) + n;
      }
    }
    return out;
  }

  void deleteWorkout(Workout w) {
    history.remove(w);
    changed();
  }

  // ----------------------------------------------------------- active workout

  void startWorkout([Routine? routine]) {
    final exercises = <WorkoutExercise>[];
    for (final re in routine?.exercises ?? const <RoutineExercise>[]) {
      exercises.add(_buildExercise(re.exerciseId,
          sets: re.sets,
          reps: re.reps,
          rest: re.restSec,
          programWeight: routine!.autoProgress ? re.workingWeight : null)
        ..group = re.group);
    }
    active = Workout(
      id: newId(),
      name: routine?.name ?? t('Workout'),
      routineId: routine?.id,
      start: DateTime.now(),
      exercises: exercises,
    );
    changed();
  }

  /// Builds an exercise pre-filled from the last session ("ghosting") or,
  /// for auto-progressing routines, from the program's working weight.
  WorkoutExercise _buildExercise(String exerciseId,
      {int sets = 3, int reps = 8, int? rest, double? programWeight}) {
    final last = lastSession(exerciseId);
    final out = <SetLog>[];
    for (var i = 0; i < sets; i++) {
      if (programWeight != null) {
        out.add(SetLog(weight: programWeight, reps: reps));
      } else if (last != null) {
        final g = last.sets[i < last.sets.length ? i : last.sets.length - 1];
        out.add(SetLog(weight: g.weight, reps: g.reps));
      } else {
        out.add(SetLog(weight: 0, reps: reps));
      }
    }
    return WorkoutExercise(
        exerciseId: exerciseId,
        sets: out,
        restSec: rest ?? settings.defaultRestSec);
  }

  void addExerciseToActive(String exerciseId) {
    final last = lastSession(exerciseId);
    active!.exercises.add(_buildExercise(exerciseId, sets: last?.sets.length ?? 3));
    changed();
  }

  void removeExerciseFromActive(int index) {
    active!.exercises.removeAt(index);
    _normalizeActive();
    changed();
  }

  void _normalizeActive() =>
      normalizeGroups<WorkoutExercise>(active!.exercises, (e) => e.group, (e, g) => e.group = g);

  /// Joins exercise [index] and the one after it into a superset.
  void supersetWithNext(int index) {
    final list = active!.exercises;
    if (index + 1 >= list.length) return;
    final a = list[index], b = list[index + 1];
    final g = a.group ?? b.group ?? newId();
    final old = b.group;
    for (final e in list) {
      if (old != null && e.group == old) e.group = g;
    }
    a.group = g;
    b.group = g;
    _normalizeActive();
    changed();
  }

  /// Takes exercise [index] out of its superset.
  void leaveSuperset(int index) {
    final list = active!.exercises;
    final (a, b) = groupRun<WorkoutExercise>(list, index, (e) => e.group);
    list[index].group = null;
    // Members after it become their own superset.
    if (index > a && index + 1 < b) {
      final tail = newId();
      for (var k = index + 1; k < b; k++) {
        list[k].group = tail;
      }
    }
    _normalizeActive();
    changed();
  }

  /// Replaces un-ticked warm-ups with fresh ones ramping up to the first
  /// working set. Returns how many were added.
  int addWarmups(int exIndex) {
    final we = active!.exercises[exIndex];
    final working = we.sets.where((x) => x.isWorking).toList();
    final target = working.where((x) => !x.done).firstOrNull ?? working.firstOrNull;
    if (target == null || target.weight <= 0) return 0;
    final ex = exercise(we.exerciseId);
    final sets = warmupSets(
      workKg: target.weight,
      unit: unit,
      barbell: ex.equipment == 'Barbell',
      bar: unit == Unit.kg ? settings.barKg : settings.barLb,
    );
    we.sets.removeWhere((x) => x.type == SetType.warmup && !x.done);
    final at = we.sets.lastIndexWhere((x) => x.type == SetType.warmup) + 1;
    we.sets.insertAll(at, sets);
    changed();
    return sets.length;
  }

  void setSetType(int exIndex, int setIndex, SetType type) {
    final set = active!.exercises[exIndex].sets[setIndex];
    set.type = type;
    if (type == SetType.warmup) set.record = false;
    changed();
  }

  void setRpe(int exIndex, int setIndex, double? rpe) {
    active!.exercises[exIndex].sets[setIndex].rpe = rpe;
    changed();
  }

  void setExerciseNote(String exerciseId, String text) {
    final t = text.trim();
    if (t.isEmpty) {
      exerciseNotes.remove(exerciseId);
    } else {
      exerciseNotes[exerciseId] = t;
    }
    changed();
  }

  void setWorkoutNote(Workout w, String text) {
    final t = text.trim();
    w.note = t.isEmpty ? null : t;
    changed();
  }

  void addSet(int exIndex) {
    final sets = active!.exercises[exIndex].sets;
    sets.add(sets.isEmpty ? SetLog(reps: 8) : sets.last.copy());
    changed();
  }

  void removeSet(int exIndex, int setIndex) {
    final removed = active!.exercises[exIndex].sets.removeAt(setIndex);
    if (identical(_restFor, removed) && restEndsAt != null) skipRest();
    changed();
  }

  /// Ticks or un-ticks a set. Ticking starts the rest timer and checks for a
  /// personal record against all history and earlier sets today.
  SetFeedback? toggleSet(int exIndex, int setIndex) {
    final we = active!.exercises[exIndex];
    final s = we.sets[setIndex];
    if (s.done) {
      s.done = false;
      s.record = false;
      // Undoing the tick undoes the rest it started.
      if (identical(_restFor, s) && restEndsAt != null) skipRest();
      changed();
      return null;
    }
    s.done = true;
    _restFor = s;
    active!.lastSetAt = DateTime.now();
    if (!s.isWorking) {
      s.record = false;
      _restAfter(exIndex);
      changed();
      return SetFeedback(false, 0);
    }
    final est = e1rm(s.weight, s.reps);
    final prior = sessionsFor(we.exerciseId);
    var best = recordsOf(prior);
    var priorBest = best.bestE1rm;
    var priorHeaviest = best.heaviest;
    for (final other in active!.exercises) {
      if (other.exerciseId != we.exerciseId) continue;
      for (final o in other.sets) {
        if (identical(o, s) || !o.done || !o.isWorking) continue;
        final v = e1rm(o.weight, o.reps);
        if (v > priorBest) priorBest = v;
        if (o.weight > priorHeaviest) priorHeaviest = o.weight;
      }
    }
    final isRecord = prior.isNotEmpty &&
        s.weight > 0 &&
        (est > priorBest + 1e-6 || s.weight > priorHeaviest + 1e-6);
    s.record = isRecord;
    _restAfter(exIndex);
    changed();
    return SetFeedback(isRecord, est);
  }

  /// In a superset, move straight on to the next exercise in the group; rest
  /// only after the last one (or when the others are finished).
  void _restAfter(int exIndex) {
    final list = active!.exercises;
    final (_, end) = groupRun<WorkoutExercise>(list, exIndex, (e) => e.group);
    final moreInGroup = [
      for (var k = exIndex + 1; k < end; k++)
        if (list[k].sets.any((x) => !x.done)) k
    ].isNotEmpty;
    if (moreInGroup) {
      if (restEndsAt != null) skipRest();
      return;
    }
    startRest(list[exIndex].restSec);
  }

  void startRest(int seconds) {
    _restTimer?.cancel();
    if (seconds <= 0) {
      restEndsAt = null;
      return;
    }
    restTotalSec = seconds;
    restEndsAt = DateTime.now().add(Duration(seconds: seconds));
    _restTimer = Timer(Duration(seconds: seconds), _restFinished);
    onRestScheduled?.call(Duration(seconds: seconds), _nextSetLabel());
    notifyListeners();
  }

  /// "Next: Bench Press (Barbell), set 2 · 82.5 kg × 8" for the rest alert.
  String _nextSetLabel() {
    final w = active;
    if (w == null) return t('Time for your next set.');
    for (final e in w.exercises) {
      for (var i = 0; i < e.sets.length; i++) {
        final s = e.sets[i];
        if (!s.done) {
          return t('Next: {0}, set {1} · {2} × {3}',
              [exercise(e.exerciseId).label, i + 1, fmtWeight(s.weight, unit), s.reps]);
        }
      }
    }
    return t('All sets done. Finish your workout.');
  }

  void adjustRest(int deltaSec) {
    if (restEndsAt == null) return;
    final remaining = restEndsAt!.difference(DateTime.now()).inSeconds + deltaSec;
    if (remaining <= 0) return skipRest();
    final total = (restTotalSec + deltaSec).clamp(remaining, 3600);
    startRest(remaining);
    restTotalSec = total;
    notifyListeners();
  }

  void skipRest() {
    _restTimer?.cancel();
    _restFor = null;
    if (restEndsAt != null) onRestCancelled?.call();
    restEndsAt = null;
    notifyListeners();
  }

  void _restFinished() {
    restEndsAt = null;
    // In the background the notification already alerted; don't buzz again
    // when the paused timer catches up on return.
    final inFront = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (inFront) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }
    notifyListeners();
  }

  void discardWorkout() {
    skipRest();
    active = null;
    changed();
  }

  WorkoutSummary finishWorkout() {
    final w = active!;
    skipRest();
    // A workout left open overnight ends a few minutes after its last set,
    // not when Finish was finally tapped.
    w.end = w.looksForgotten ? w.lastSetAt!.add(const Duration(minutes: 3)) : DateTime.now();
    for (final e in w.exercises) {
      e.sets.removeWhere((s) => !s.done);
    }
    w.exercises.removeWhere((e) => e.sets.isEmpty);
    normalizeGroups<WorkoutExercise>(w.exercises, (e) => e.group, (e, g) => e.group = g);

    final records = <String>[];
    for (final e in w.exercises) {
      final pr = e.sets.where((s) => s.record).toList();
      if (pr.isEmpty) continue;
      final best = pr.reduce((a, b) => e1rm(a.weight, a.reps) >= e1rm(b.weight, b.reps) ? a : b);
      records.add(t('{0}: {1} × {2} (est. max {3})', [
        exercise(e.exerciseId).label,
        fmtWeight(best.weight, unit),
        best.reps,
        fmtEst(e1rm(best.weight, best.reps), unit),
      ]));
    }

    final previous = w.routineId == null ? null : lastWorkoutOfRoutine(w.routineId!);

    final progression = <ProgressionChange>[];
    final routine = routines.where((r) => r.id == w.routineId).firstOrNull;
    if (routine != null && routine.autoProgress && pro) {
      for (final re in routine.exercises) {
        if (re.increment <= 0) continue;
        final logged = w.exercises
            .where((e) => e.exerciseId == re.exerciseId)
            .expand((e) => e.sets)
            .where((x) => x.isWorking)
            .toList();
        progression.add(applyLinearProgression(re, logged, unit));
      }
    }

    if (w.exercises.any((e) => e.doneSets.isNotEmpty)) {
      history.add(w);
      if (w.routineId != null) nextRoutineId = null;
    }
    active = null;

    final now = DateTime.now();
    final weekStart = AppState.weekStart(now);
    final lastWeekStart = DateTime(weekStart.year, weekStart.month, weekStart.day - 7);
    double vol(DateTime from, DateTime to) => history
        .where((h) => !h.start.isBefore(from) && h.start.isBefore(to))
        .fold(0.0, (t, h) => t + h.volume);

    changed();
    if (w.exercises.any((e) => e.doneSets.isNotEmpty)) onWorkoutSaved?.call();
    return WorkoutSummary(
      w,
      records,
      previous,
      vol(weekStart, now.add(const Duration(days: 1))),
      vol(lastWeekStart, lastWeekStart.add(now.difference(weekStart))),
      progression,
    );
  }

  // ---------------------------------------------------------------- routines

  Routine routineFromWorkout(Workout w, String name) => Routine(
        id: newId(),
        name: name,
        exercises: [
          for (final e in w.exercises)
            RoutineExercise(
                exerciseId: e.exerciseId,
                sets: e.sets.where((x) => x.isWorking).length.clamp(1, 99),
                reps: e.sets.isEmpty ? 8 : e.sets.last.reps,
                restSec: e.restSec,
                group: e.group)
        ],
      );

  /// Builds routines from the most recent workout of each name in the last
  /// [lookback] workouts (used after importing from another app).
  List<Routine> routinesFromHistory({int lookback = 30, int max = 6}) {
    final seen = <String>{};
    final created = <Routine>[];
    for (final w in history.reversed.take(lookback)) {
      if (w.exercises.isEmpty || !seen.add(w.name.toLowerCase())) continue;
      final r = routineFromWorkout(w, w.name);
      created.add(r);
      if (created.length == max) break;
    }
    final byName = {for (final r in created) r.name.toLowerCase(): r.id};
    for (final w in history) {
      w.routineId ??= byName[w.name.toLowerCase()];
    }
    routines.addAll(created.reversed);
    changed();
    return created;
  }

  void saveRoutine(Routine r) {
    final i = routines.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      routines[i] = r;
    } else {
      routines.add(r);
    }
    changed();
  }

  void deleteRoutine(Routine r) {
    routines.removeWhere((x) => x.id == r.id);
    changed();
  }

  void reorderRoutines(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    routines.insert(newIndex, routines.removeAt(oldIndex));
    changed();
  }

  /// Adds a built-in program's routines. Starting weights come from history
  /// when available (so the program picks up where the lifter already is).
  List<Routine> addProgram(ProgramTemplate p) {
    final created = p.build();
    for (final r in created) {
      for (final re in r.exercises) {
        if (unit == Unit.lb && re.increment > 0) {
          re.increment = fromDisplay(
              ((toDisplay(re.increment, Unit.lb) / 2.5).round() * 2.5).clamp(2.5, 100),
              Unit.lb);
        }
        final last = lastSession(re.exerciseId);
        if (last != null && last.topWeight > 0) re.workingWeight = last.topWeight;
      }
    }
    routines.insertAll(0, created);
    nextRoutineId = created.first.id;
    changed();
    return created;
  }

  // ---------------------------------------------------------------- settings

  void unlockPro() {
    if (pro) return;
    pro = true;
    changed();
    onWorkoutSaved?.call(); // lets the first automatic backup happen straight away
  }

  void updateSettings(void Function(Settings s) f) {
    f(settings);
    changed();
  }

  // ------------------------------------------------------- import / export

  /// Merges imported workouts, skipping ones already in history.
  int mergeImported(ImportResult result) {
    final existing = {for (final w in history) '${w.start.toIso8601String()}|${w.name}'};
    var added = 0;
    for (final w in result.workouts) {
      if (existing.add('${w.start.toIso8601String()}|${w.name}')) {
        history.add(w);
        added++;
      }
    }
    history.sort((a, b) => a.start.compareTo(b.start));
    _reindex();
    changed();
    return added;
  }

  String exportCsv() => exportWorkoutCsv(history, (id) => exercise(id).name);

  String exportBackup() => const JsonEncoder.withIndent(' ').convert(toJson());

  void restoreBackup(String json) {
    final data = jsonDecode(json);
    if (data is! Map<String, dynamic> || data['history'] is! List) {
      throw const FormatException('This is not an IronLog backup file.');
    }
    skipRest();
    // Pro comes from the store, never from a file.
    final hadPro = pro;
    _fromJson(data);
    pro = hadPro;
    _reindex();
    changed();
  }

  /// Fills history with three months of realistic training (for demos).
  void loadDemoData() {
    final now = DateTime.now();
    final plan = <String, List<(String, double, int)>>{
      'Push Day': [('bench-press-barbell', 60, 8), ('overhead-press-dumbbell', 16, 10), ('lateral-raise-dumbbell', 8, 15)],
      'Pull Day': [('bent-over-row-barbell', 50, 8), ('lat-pulldown-cable', 45, 12), ('bicep-curl-dumbbell', 10, 12)],
      'Leg Day': [('squat-barbell', 70, 6), ('romanian-deadlift-barbell', 60, 8), ('leg-press-machine', 120, 12)],
    };
    final names = plan.keys.toList();
    var day = 0;
    for (var i = 0; i < 36; i++) {
      day += i % 3 == 2 ? 3 : 2;
      final name = names[i % 3];
      final date = now.subtract(Duration(days: 92 - day)).copyWith(hour: 18, minute: 0);
      if (!date.isBefore(now)) break;
      final week = i ~/ 3;
      final routine = routines.where((r) => r.name == name).firstOrNull;
      history.add(Workout(
        id: newId(),
        name: name,
        routineId: routine?.id,
        start: date,
        end: date.add(const Duration(minutes: 55)),
        exercises: [
          for (final (id, base, reps) in plan[name]!)
            WorkoutExercise(exerciseId: id, sets: [
              for (var s = 0; s < 3; s++)
                SetLog(
                    weight: base + (base >= 40 ? 2.5 : 1) * week,
                    reps: reps - (s == 2 && week.isOdd ? 1 : 0),
                    done: true)
            ])
        ],
      ));
    }
    history.sort((a, b) => a.start.compareTo(b.start));
    changed();
  }
}
