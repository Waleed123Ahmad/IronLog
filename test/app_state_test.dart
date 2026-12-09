import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/data/storage.dart';
import 'package:ironlog/data/templates.dart';
import 'package:ironlog/models.dart';
import 'package:ironlog/state/app_state.dart';

Future<AppState> freshState([MemoryStore? store]) async {
  final s = AppState(store ?? MemoryStore());
  await s.load();
  return s;
}

/// Logs one workout of [routine] with every set ticked at [weight] × [reps].
void logWorkout(AppState s, Routine routine, double weight, int reps) {
  s.startWorkout(routine);
  for (var e = 0; e < s.active!.exercises.length; e++) {
    for (var i = 0; i < s.active!.exercises[e].sets.length; i++) {
      final set = s.active!.exercises[e].sets[i];
      set.weight = weight;
      set.reps = reps;
      s.toggleSet(e, i);
    }
  }
  s.finishWorkout();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first launch seeds starter routines', () async {
    final s = await freshState();
    expect(s.routines.map((r) => r.name), ['Push Day', 'Pull Day', 'Leg Day']);
    expect(s.todaysRoutine!.name, 'Push Day');
  });

  test('ghosting pre-fills last session and rotation moves on', () async {
    final s = await freshState();
    final push = s.routines.first;
    logWorkout(s, push, 80, 8);
    expect(s.todaysRoutine!.name, 'Pull Day');

    s.startWorkout(push);
    final bench = s.active!.exercises.first;
    expect(bench.sets.first.weight, 80);
    expect(bench.sets.first.reps, 8);
    s.discardWorkout();
  });

  test('beating the best set is flagged as a record', () async {
    final s = await freshState();
    final push = s.routines.first;
    logWorkout(s, push, 80, 8);

    s.startWorkout(push);
    final set = s.active!.exercises.first.sets.first;
    expect(s.toggleSet(0, 0)!.record, isFalse, reason: 'same as last time');
    s.toggleSet(0, 0); // untick
    set.weight = 82.5;
    expect(s.toggleSet(0, 0)!.record, isTrue);
    final summary = s.finishWorkout();
    expect(summary.records, hasLength(1));
    expect(summary.previousSameRoutine, isNotNull);
  });

  test('unticked sets are dropped and empty workouts not saved', () async {
    final s = await freshState();
    s.startWorkout(s.routines.first);
    s.finishWorkout();
    expect(s.history, isEmpty);
  });

  test('program routines progress and become next', () async {
    final s = await freshState();
    s.unlockPro();
    final created = s.addProgram(programTemplates.first);
    expect(s.todaysRoutine!.id, created.first.id);
    final a = created.first;
    a.exercises.first.workingWeight = 60;
    logWorkout(s, a, 60, 5);
    expect(a.exercises.first.workingWeight, 65, reason: 'squat +5 kg');
    expect(s.todaysRoutine!.name, 'LP - Workout B');
  });

  test('data survives a reload', () async {
    final store = MemoryStore();
    final s = await freshState(store);
    logWorkout(s, s.routines.first, 70, 10);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final reloaded = await freshState(store);
    expect(reloaded.history, hasLength(1));
    expect(reloaded.history.first.volume, s.history.first.volume);
  });

  test('backup restore replaces data', () async {
    final s = await freshState();
    logWorkout(s, s.routines.first, 70, 10);
    final backup = s.exportBackup();
    final other = await freshState();
    other.restoreBackup(backup);
    expect(other.history, hasLength(1));
    expect(() => other.restoreBackup(jsonEncode({'x': 1})), throwsFormatException);
  });

  test('stats: week count and streak', () async {
    final s = await freshState();
    logWorkout(s, s.routines.first, 70, 10);
    expect(s.workoutsThisWeek, 1);
    expect(s.streakWeeks, 1);
  });
}
