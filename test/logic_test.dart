import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/logic/csv.dart';
import 'package:ironlog/logic/importers.dart';
import 'package:ironlog/logic/plates.dart';
import 'package:ironlog/logic/progression.dart';
import 'package:ironlog/logic/stats.dart';
import 'package:ironlog/logic/units.dart';
import 'package:ironlog/models.dart';

void main() {
  group('e1rm', () {
    test('single rep is its own max', () => expect(e1rm(100, 1), 100));
    test('Epley formula', () => expect(e1rm(100, 5), closeTo(116.67, 0.01)));
    test('no reps is zero', () => expect(e1rm(100, 0), 0));
  });

  group('plates', () {
    const kg = <double>[25, 20, 15, 10, 5, 2.5, 1.25];
    test('92.5 kg on a 20 kg bar', () {
      final r = calcPlates(92.5, 20, kg);
      expect(r.perSide, [25, 10, 1.25]);
      expect(r.exact, isTrue);
    });
    test('below the bar loads nothing', () => expect(calcPlates(15, 20, kg).perSide, isEmpty));
    test('reports the closest when not exact', () {
      final r = calcPlates(101, 20, kg);
      expect(r.achieved, 100);
      expect(r.exact, isFalse);
    });
    test('pounds', () => expect(calcPlates(225, 45, [45, 35, 25, 10, 5, 2.5]).perSide, [45, 45]));
  });

  group('units', () {
    test('lb round trip', () => expect(fmtNum(toDisplay(fromDisplay(225, Unit.lb), Unit.lb)), '225'));
    test('format trims zeros', () {
      expect(fmtNum(82.5), '82.5');
      expect(fmtNum(80), '80');
      expect(fmtNum(1.25), '1.25');
    });
  });

  group('linear progression', () {
    List<SetLog> sets(double w, List<int> reps) =>
        [for (final r in reps) SetLog(weight: w, reps: r, done: true)];

    test('all reps hit adds the increment', () {
      final re = RoutineExercise(exerciseId: 'x', sets: 3, reps: 5, increment: 2.5, workingWeight: 60);
      final c = applyLinearProgression(re, sets(60, [5, 5, 5]), Unit.kg);
      expect(c.outcome, ProgressionOutcome.increased);
      expect(re.workingWeight, 62.5);
    });

    test('a miss repeats the weight', () {
      final re = RoutineExercise(exerciseId: 'x', sets: 3, reps: 5, workingWeight: 60);
      applyLinearProgression(re, sets(60, [5, 5, 4]), Unit.kg);
      expect(re.workingWeight, 60);
      expect(re.fails, 1);
    });

    test('three misses deload 10% to a loadable weight', () {
      final re = RoutineExercise(exerciseId: 'x', sets: 3, reps: 5, workingWeight: 100, fails: 2);
      final c = applyLinearProgression(re, sets(100, [5, 4, 3]), Unit.kg);
      expect(c.outcome, ProgressionOutcome.deloaded);
      expect(re.workingWeight, 90);
      expect(re.fails, 0);
    });

    test('skipped exercise changes nothing', () {
      final re = RoutineExercise(exerciseId: 'x', workingWeight: 50);
      expect(applyLinearProgression(re, [], Unit.kg).outcome, ProgressionOutcome.notPerformed);
      expect(re.workingWeight, 50);
    });
  });

  group('csv', () {
    test('quotes, commas and CRLF', () {
      final rows = parseCsv('a,"b, c","say ""hi"""\r\n1,2,3\r\n');
      expect(rows, [
        ['a', 'b, c', 'say "hi"'],
        ['1', '2', '3'],
      ]);
    });
    test('semicolon files', () => expect(parseCsv('a;b\n1;2').last, ['1', '2']));
    test('round trip', () {
      final out = toCsv([
        ['x, y', 'plain'],
      ]);
      expect(parseCsv(out).first, ['x, y', 'plain']);
    });
  });

  group('import', () {
    String resolve(String n) => n.toLowerCase().replaceAll(' ', '-');

    test('Strong export (skips rest-timer rows)', () {
      const strong = 'Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE\n'
          '2026-11-20 18:00:00,Push Day,1h 5m,Bench Press (Barbell),1,80,8,0,0,,,\n'
          '2026-11-20 18:00:00,Push Day,1h 5m,Bench Press (Barbell),2,80,7,0,0,,,\n'
          '2026-11-20 18:00:00,Push Day,1h 5m,Bench Press (Barbell),Rest Timer,0,0,0,90,,,\n'
          '2026-11-22 18:00:00,Leg Day,50m,Squat (Barbell),1,100,5,0,0,,,\n';
      final r = importWorkoutCsv(strong, resolveExercise: resolve);
      expect(r.source, 'Strong');
      expect(r.workouts, hasLength(2));
      expect(r.workouts.first.exercises.single.sets.map((s) => s.reps), [8, 7]);
      expect(r.workouts.first.duration, const Duration(hours: 1, minutes: 5));
    });

    test('Strong export in pounds', () {
      const strong = 'Date,Workout Name,Exercise Name,Set Order,Weight,Reps\n'
          '2026-11-20 18:00:00,A,Squat,1,225,5\n';
      final r = importWorkoutCsv(strong, resolveExercise: resolve, assumedUnit: Unit.lb);
      expect(r.workouts.single.exercises.single.sets.single.weight, closeTo(102.06, 0.01));
    });

    test('Hevy export', () {
      const hevy = '"title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_kg","reps","distance_km","duration_seconds","rpe"\n'
          '"Pull","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Deadlift (Barbell)","","","0","normal","140","5","","",""\n'
          '"Pull","26 Nov 2026, 18:05","26 Nov 2026, 19:00","","Deadlift (Barbell)","","","1","normal","140","5","","",""\n';
      final r = importWorkoutCsv(hevy, resolveExercise: resolve);
      expect(r.source, 'Hevy');
      expect(r.workouts.single.start, DateTime(2026, 11, 26, 18, 5));
      expect(r.setCount, 2);
    });

    test('IronLog export re-imports', () {
      final w = Workout(
        id: '1',
        name: 'Push',
        start: DateTime(2026, 12, 1, 18),
        end: DateTime(2026, 12, 1, 19),
        exercises: [
          WorkoutExercise(exerciseId: 'bench', sets: [SetLog(weight: 82.5, reps: 8, done: true)]),
        ],
      );
      final csv = exportWorkoutCsv([w], (id) => 'Bench Press (Barbell)');
      final r = importWorkoutCsv(csv, resolveExercise: resolve);
      expect(r.source, 'IronLog');
      expect(r.workouts.single.exercises.single.sets.single.weight, 82.5);
    });

    test('unknown file is rejected', () {
      expect(() => importWorkoutCsv('a,b\n1,2', resolveExercise: resolve), throwsA(isA<ImportException>()));
    });
  });
}
