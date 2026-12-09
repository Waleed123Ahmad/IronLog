import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/data/storage.dart';
import 'package:ironlog/data/templates.dart';
import 'package:ironlog/models.dart';
import 'package:ironlog/services/backups.dart';
import 'package:ironlog/state/app_state.dart';
import 'package:ironlog/screens/today_screen.dart' show isoWeek;
import 'package:ironlog/theme.dart';

Future<AppState> fresh() async {
  final s = AppState(MemoryStore());
  await s.load();
  return s;
}

void main() {
  test('new installs start un-onboarded; old data counts as onboarded', () async {
    final s = await fresh();
    expect(s.settings.onboarded, isFalse);
    expect(Settings.fromJson({}).onboarded, isTrue);
  });

  test('auto-progress only moves weights with Pro', () async {
    final s = await fresh();
    final r = s.addProgram(programTemplates.first).first;
    final start = r.exercises.first.workingWeight;
    s.startWorkout(r);
    for (var x = 0; x < s.active!.exercises.length; x++) {
      for (var i = 0; i < s.active!.exercises[x].sets.length; i++) {
        s.toggleSet(x, i);
      }
    }
    s.finishWorkout();
    expect(r.exercises.first.workingWeight, start, reason: 'free users keep their weights');
  });

  test('restoring a backup never grants or removes Pro', () async {
    final a = await fresh();
    a.unlockPro();
    final backup = a.exportBackup();
    final b = await fresh();
    b.restoreBackup(backup);
    expect(b.pro, isFalse);
    a.restoreBackup(backup.replaceAll('"pro": true', '"pro": false'));
    expect(a.pro, isTrue);
  });

  test('rest timer calls the notification hooks', () async {
    final s = await fresh();
    Duration? scheduled;
    var cancelled = 0;
    s.onRestScheduled = (d, _) => scheduled = d;
    s.onRestCancelled = () => cancelled++;
    s.startWorkout(s.routines.first);
    final e = s.active!.exercises.first;
    s.toggleSet(0, 0);
    expect(scheduled, Duration(seconds: e.restSec));
    s.skipRest();
    expect(cancelled, 1);
    s.discardWorkout();
  });

  test('sets per muscle counts finished sets in range', () async {
    final s = await fresh();
    s.loadDemoData();
    final all = s.setsPerMuscle(DateTime(2000), DateTime.now().add(const Duration(days: 1)));
    expect(all['Chest'], greaterThan(0));
    expect(s.setsPerMuscle(DateTime(2000), DateTime(2001)), isEmpty);
  });

  test('routines can be rebuilt from imported history', () async {
    final s = await fresh();
    s.loadDemoData();
    for (final r in [...s.routines]) {
      s.deleteRoutine(r);
    }
    final made = s.routinesFromHistory();
    expect(made.map((r) => r.name).toSet(), {'Push Day', 'Pull Day', 'Leg Day'});
    expect(s.history.every((w) => w.routineId != null), isTrue);
  });

  test('backup file names round-trip', () {
    final t = DateTime(2026, 12, 6, 15, 26, 31);
    expect(backupFileName(t), 'ironlog-2026-12-06-152631.json');
    expect(backupTimeFromName(backupFileName(t)), t);
    expect(backupTimeFromName('ironlog.json'), isNull);
  });

  test('unlocking Pro asks for a first backup', () async {
    final s = await fresh();
    var asked = 0;
    s.onWorkoutSaved = () => asked++;
    s.unlockPro();
    s.unlockPro();
    expect(asked, 1);
  });

  test('week start is always Monday at midnight, even across clock changes', () {
    for (final d in [DateTime(2026, 3, 29, 12), DateTime(2026, 10, 25, 1), DateTime(2026, 12, 6, 23, 59)]) {
      final w = AppState.weekStart(d);
      expect(w.weekday, DateTime.monday);
      expect((w.hour, w.minute), (0, 0));
      expect(d.difference(w).inDays, lessThan(7));
    }
  });

  test('a workout left open overnight ends just after its last set', () async {
    final s = await fresh();
    s.startWorkout(s.routines.first);
    s.toggleSet(0, 0);
    final last = DateTime.now().subtract(const Duration(hours: 18));
    s.active!
      ..start = last.subtract(const Duration(minutes: 20))
      ..lastSetAt = last;
    final summary = s.finishWorkout();
    expect(summary.workout.duration, const Duration(minutes: 23));
  });

  test('a 0 kg slip does not replace the real last-time numbers', () async {
    final s = await fresh();
    s.loadDemoData();
    const bench = 'bench-press-barbell';
    final real = s.lastSession(bench)!.topWeight;
    s.startWorkout();
    s.addExerciseToActive(bench);
    for (final set in s.active!.exercises.first.sets) {
      set.weight = 0;
    }
    s.toggleSet(0, 0);
    s.finishWorkout();
    expect(s.lastSession(bench)!.topWeight, real);
  });

  test('ISO week numbers', () {
    expect(isoWeek(DateTime(2026, 12, 7)), 50);
    expect(isoWeek(DateTime(2026, 1, 1)), 1); // a Thursday
    expect(isoWeek(DateTime(2027, 1, 1)), 53); // a Friday: still 2026's last week
    expect(isoWeek(DateTime(2026, 12, 28)), 53);
  });

  test('accent swap', () {
    expect(applyAccent('ice'), isTrue);
    expect(Palette.lime, accents.firstWhere((a) => a.id == 'ice').main);
    expect(applyAccent('ice'), isFalse);
    applyAccent('lime');
  });
}
