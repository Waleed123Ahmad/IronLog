import '../models.dart';
import 'units.dart';

/// Outcome of a session for one auto-progressing exercise.
enum ProgressionOutcome { increased, failed, deloaded, notPerformed }

class ProgressionChange {
  final String exerciseId;
  final ProgressionOutcome outcome;
  final double? from;
  final double? to;
  ProgressionChange(this.exerciseId, this.outcome, this.from, this.to);
}

/// Linear progression: hit every target set and rep at the working weight and
/// the weight goes up by the increment next time. Miss three sessions in a
/// row and the weight drops 10% (rounded to a loadable step).
ProgressionChange applyLinearProgression(
    RoutineExercise re, List<SetLog> logged, Unit unit) {
  final done = logged.where((s) => s.done && s.reps > 0).toList();
  if (done.isEmpty) {
    return ProgressionChange(re.exerciseId, ProgressionOutcome.notPerformed,
        re.workingWeight, re.workingWeight);
  }
  final base = re.workingWeight ??
      done.map((s) => s.weight).reduce((a, b) => a > b ? a : b);
  final qualifying =
      done.where((s) => s.weight + 1e-6 >= base && s.reps >= re.reps).length;
  final from = base;

  if (qualifying >= re.sets) {
    re.workingWeight = base + re.increment;
    re.fails = 0;
    return ProgressionChange(
        re.exerciseId, ProgressionOutcome.increased, from, re.workingWeight);
  }

  re.fails += 1;
  if (re.fails >= 3) {
    final step = fromDisplay(weightStep(unit), unit);
    final deloaded = ((base * 0.9) / step).round() * step;
    re.workingWeight = deloaded;
    re.fails = 0;
    return ProgressionChange(
        re.exerciseId, ProgressionOutcome.deloaded, from, deloaded);
  }
  re.workingWeight = base;
  return ProgressionChange(re.exerciseId, ProgressionOutcome.failed, from, base);
}
