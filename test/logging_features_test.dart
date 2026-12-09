import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/data/storage.dart';
import 'package:ironlog/logic/importers.dart';
import 'package:ironlog/logic/warmups.dart';
import 'package:ironlog/models.dart';
import 'package:ironlog/state/app_state.dart';

Future<AppState> fresh([MemoryStore? store]) async {
  final s = AppState(store ?? MemoryStore());
  await s.load();
  return s;
}

String resolve(String name) => name.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), '-');

void main() {
  group('warm-up calculator', () {
    List<(double, int)> plan(double kg, {bool barbell = true, Unit unit = Unit.kg, double bar = 20}) => [
          for (final s in warmupSets(workKg: kg, unit: unit, barbell: barbell, bar: bar))
            (double.parse((unit == Unit.kg ? s.weight : s.weight / 0.45359237).toStringAsFixed(2)), s.reps)
        ];

    test('barbell ramps from the empty bar', () {
      expect(plan(100), [(20, 10), (40, 5), (60, 3), (80, 2)]);
    });

    test('light barbell work gets fewer warm-ups', () {
      expect(plan(30), [(20, 10), (22.5, 2)]);
      expect(plan(20), isEmpty);
    });

    test('dumbbells and machines get two ramp sets', () {
      expect(plan(30, barbell: false), [(15, 8), (22.5, 4)]);
    });

    test('pounds use a 45 lb bar and 5 lb steps', () {
      expect(plan(225 * 0.45359237, unit: Unit.lb, bar: 45), [(45, 10), (90, 5), (135, 3), (180, 2)]);
    });

    test('all warm-ups are marked as warm-ups', () {
      expect(warmupSets(workKg: 100, unit: Unit.kg, barbell: true, bar: 20).every((s) => !s.isWorking), isTrue);
    });
  });

  group('warm-up sets in a workout', () {
    test('are added before the working sets and replaced, not stacked', () async {
      final s = await fresh();
      s.startWorkout();
      s.addExerciseToActive('squat-barbell');
      for (final x in s.active!.exercises.first.sets) {
        x.weight = 100;
      }
      expect(s.addWarmups(0), 4);
      expect(s.addWarmups(0), 4);
      final sets = s.active!.exercises.first.sets;
      expect(sets.map((x) => x.type.code).join(), 'WWWW');
      expect(sets.length, 7);
    });

    test("don't count as records, volume or last-time numbers", () async {
      final s = await fresh();
      s.loadDemoData();
      const bench = 'bench-press-barbell';
      final best = s.lastSession(bench)!.topWeight;
      s.startWorkout();
      s.addExerciseToActive(bench);
      final we = s.active!.exercises.first;
      we.sets
        ..clear()
        ..add(SetLog(weight: best + 50, reps: 10, type: SetType.warmup))
        ..add(SetLog(weight: 20, reps: 5));
      final fb = s.toggleSet(0, 0)!;
      expect(fb.record, isFalse);
      s.toggleSet(0, 1);
      final summary = s.finishWorkout();
      expect(summary.workout.volume, 100);
      expect(summary.workout.loggedSetCount, 2);
      expect(s.lastSession(bench)!.sets.single.weight, 20);
    });

    test('a workout of only warm-ups is not saved', () async {
      final s = await fresh();
      s.startWorkout();
      s.addExerciseToActive('squat-barbell');
      s.setSetType(0, 0, SetType.warmup);
      s.toggleSet(0, 0);
      s.finishWorkout();
      expect(s.history, isEmpty);
    });
  });

  group('supersets', () {
    test('rest waits until the last exercise of the superset', () async {
      final s = await fresh();
      var rests = 0;
      s.onRestScheduled = (_, _) => rests++;
      s.startWorkout();
      s.addExerciseToActive('bench-press-barbell');
      s.addExerciseToActive('bent-over-row-barbell');
      s.supersetWithNext(0);
      s.toggleSet(0, 0);
      expect(s.restEndsAt, isNull);
      expect(rests, 0);
      s.toggleSet(1, 0);
      expect(s.restEndsAt, isNotNull);
      expect(rests, 1);
      s.discardWorkout();
    });

    test('leaving the middle of a superset splits it', () async {
      final s = await fresh();
      s.startWorkout();
      for (final id in ['squat-barbell', 'bench-press-barbell', 'bent-over-row-barbell', 'deadlift-barbell']) {
        s.addExerciseToActive(id);
      }
      s.supersetWithNext(0);
      s.supersetWithNext(1);
      s.supersetWithNext(2);
      final g = s.active!.exercises.map((e) => e.group).toSet();
      expect(g, hasLength(1));
      s.leaveSuperset(1);
      final ex = s.active!.exercises;
      expect(ex[0].group, isNull, reason: 'left alone, so no longer a superset');
      expect(ex[1].group, isNull);
      expect(ex[2].group, isNotNull);
      expect(ex[2].group, ex[3].group);
    });

    test('routine supersets carry into the workout and back', () async {
      final s = await fresh();
      final r = s.routines.first;
      r.exercises[0].group = 'x';
      r.exercises[1].group = 'x';
      s.startWorkout(r);
      expect(s.active!.exercises[0].group, s.active!.exercises[1].group);
      expect(s.active!.exercises[0].group, isNotNull);
      s.toggleSet(0, 0);
      s.toggleSet(1, 0);
      final w = s.finishWorkout().workout;
      final copy = s.routineFromWorkout(w, 'Copy');
      expect(copy.exercises[0].group, copy.exercises[1].group);
    });

    test('normalize clears singles and separates repeated ids', () {
      final items = ['a', 'a', null, 'a', 'b', 'b', 'c'];
      normalizeGroups<int>(List.generate(items.length, (i) => i), (i) => items[i], (i, g) => items[i] = g);
      expect(items[3], isNull);
      expect(items[6], isNull);
      expect(items[0], items[1]);
      expect(items[4], items[5]);
    });
  });

  group('rest timer follows the tick', () {
    test('un-ticking the set that started the rest stops it', () async {
      final s = await fresh();
      var cancelled = 0;
      s.onRestCancelled = () => cancelled++;
      s.startWorkout(s.routines.first);
      s.toggleSet(0, 0);
      expect(s.restEndsAt, isNotNull);
      s.toggleSet(0, 0);
      expect(s.restEndsAt, isNull);
      expect(cancelled, 1, reason: 'the lock-screen alert is cancelled too');
      s.discardWorkout();
    });

    test('un-ticking an earlier set leaves the current rest running', () async {
      final s = await fresh();
      s.startWorkout(s.routines.first);
      s.toggleSet(0, 0);
      s.toggleSet(0, 1);
      s.toggleSet(0, 0);
      expect(s.restEndsAt, isNotNull);
      s.discardWorkout();
    });

    test('deleting the set that started the rest stops it', () async {
      final s = await fresh();
      s.startWorkout(s.routines.first);
      s.toggleSet(0, 2);
      s.removeSet(0, 2);
      expect(s.restEndsAt, isNull);
      s.discardWorkout();
    });
  });

  group('set details and notes', () {
    test('RPE and set type survive a reload', () async {
      final store = MemoryStore();
      final s = await fresh(store);
      s.startWorkout();
      s.addExerciseToActive('squat-barbell');
      s.setSetType(0, 1, SetType.drop);
      s.setRpe(0, 0, 8.5);
      s.setExerciseNote('squat-barbell', '  Safety pins on 7  ');
      s.setWorkoutNote(s.active!, 'Felt quick');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final again = await fresh(store);
      final sets = again.active!.exercises.first.sets;
      expect(sets[0].rpe, 8.5);
      expect(sets[1].type, SetType.drop);
      expect(again.exerciseNotes['squat-barbell'], 'Safety pins on 7');
      expect(again.active!.note, 'Felt quick');
      again.setExerciseNote('squat-barbell', '');
      expect(again.exerciseNotes, isEmpty);
    });

    test('RPE label shows reps in reserve', () {
      expect(rpeLabel(8), 'RPE 8 · 2 in reserve');
      expect(rpeLabel(9.5), 'RPE 9.5 · 0.5 in reserve');
    });
  });

  group('CSV', () {
    test('Strong warm-up, drop and failure sets with RPE and notes', () {
      const strong = 'Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE\n'
          '2026-11-20 18:00:00,Push,1h,Bench Press (Barbell),W,40,10,0,0,,Good day,\n'
          '2026-11-20 18:00:00,Push,1h,Bench Press (Barbell),1,80,8,0,0,,Good day,8\n'
          '2026-11-20 18:00:00,Push,1h,Bench Press (Barbell),D,60,10,0,0,,Good day,\n'
          '2026-11-20 18:00:00,Push,1h,Bench Press (Barbell),F,60,6,0,0,,Good day,10\n'
          '2026-11-20 18:00:00,Push,1h,Bench Press (Barbell),Rest Timer,0,0,0,90,,,\n';
      final w = importWorkoutCsv(strong, resolveExercise: resolve).workouts.single;
      final sets = w.exercises.single.sets;
      expect(sets.map((x) => x.type), [SetType.warmup, SetType.normal, SetType.drop, SetType.failure]);
      expect(sets.map((x) => x.rpe), [null, 8, null, 10]);
      expect(w.note, 'Good day');
      expect(w.doneSetCount, 3);
    });

    test('Hevy set types, RPE and supersets', () {
      const hevy = '"title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_kg","reps","distance_km","duration_seconds","rpe"\n'
          '"Arms","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Curl","0","","0","warmup","10","12","","",""\n'
          '"Arms","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Curl","0","","1","normal","20","10","","","9"\n'
          '"Arms","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Pushdown","0","","0","dropset","30","12","","",""\n'
          '"Arms","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Dip","","","0","failure","0","15","","",""\n';
      final w = importWorkoutCsv(hevy, resolveExercise: resolve).workouts.single;
      expect(w.exercises[0].sets.map((x) => x.type), [SetType.warmup, SetType.normal]);
      expect(w.exercises[0].sets[1].rpe, 9);
      expect(w.exercises[1].sets.single.type, SetType.drop);
      expect(w.exercises[2].sets.single.type, SetType.failure);
      expect(w.exercises[0].group, isNotNull);
      expect(w.exercises[0].group, w.exercises[1].group);
      expect(w.exercises[2].group, isNull);
    });

    test('IronLog export keeps types, RPE and notes', () {
      final w = Workout(
        id: '1',
        name: 'Push',
        start: DateTime(2026, 12, 1, 18),
        end: DateTime(2026, 12, 1, 19),
        note: 'Gym was packed, "busy"',
        exercises: [
          WorkoutExercise(exerciseId: 'bench', sets: [
            SetLog(weight: 40, reps: 10, done: true, type: SetType.warmup),
            SetLog(weight: 82.5, reps: 8, done: true, rpe: 8.5),
            SetLog(weight: 60, reps: 12, done: true, type: SetType.drop),
          ]),
        ],
      );
      final csv = exportWorkoutCsv([w], (id) => 'Bench Press (Barbell)');
      final r = importWorkoutCsv(csv, resolveExercise: resolve);
      expect(r.source, 'IronLog');
      final back = r.workouts.single;
      expect(back.note, 'Gym was packed, "busy"');
      expect(back.exercises.single.sets.map((x) => (x.type, x.rpe, x.weight)), [
        (SetType.warmup, null, 40),
        (SetType.normal, 8.5, 82.5),
        (SetType.drop, null, 60),
      ]);
    });
  });
}
