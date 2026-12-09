import '../models.dart';

/// Estimated one-rep max (Epley). A single rep is its own max.
double e1rm(double weight, int reps) {
  if (reps <= 0 || weight <= 0) return 0;
  if (reps == 1) return weight;
  return weight * (1 + reps / 30);
}

/// One finished session of one exercise, for charts and history.
class ExerciseSession {
  final DateTime date;
  final String workoutName;
  final List<SetLog> sets;

  ExerciseSession(this.date, this.workoutName, this.sets);

  double get bestE1rm => sets.fold(0.0, (m, s) {
        final v = e1rm(s.weight, s.reps);
        return v > m ? v : m;
      });
  double get topWeight =>
      sets.fold(0.0, (m, s) => s.reps > 0 && s.weight > m ? s.weight : m);
  double get volume => sets.fold(0.0, (t, s) => t + s.weight * s.reps);
  int get totalReps => sets.fold(0, (t, s) => t + s.reps);
}

class ExerciseRecords {
  double bestE1rm = 0;
  double heaviest = 0;
  double bestSessionVolume = 0;
  int mostReps = 0;

  bool get isEmpty => bestE1rm == 0 && mostReps == 0;
}

ExerciseRecords recordsOf(Iterable<ExerciseSession> sessions) {
  final r = ExerciseRecords();
  for (final s in sessions) {
    if (s.bestE1rm > r.bestE1rm) r.bestE1rm = s.bestE1rm;
    if (s.topWeight > r.heaviest) r.heaviest = s.topWeight;
    if (s.volume > r.bestSessionVolume) r.bestSessionVolume = s.volume;
    for (final set in s.sets) {
      if (set.reps > r.mostReps) r.mostReps = set.reps;
    }
  }
  return r;
}
