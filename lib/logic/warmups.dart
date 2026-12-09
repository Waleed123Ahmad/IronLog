import '../models.dart';
import 'units.dart';

/// Warm-up sets leading up to a working weight, lightest first.
///
/// Barbell lifts start with the empty bar, then about 40%, 60% and 80% of the
/// working weight for 5, 3 and 2 reps. Other equipment gets two ramp sets at
/// about 50% and 75%. Weights are rounded down to a loadable step, and steps
/// that would repeat a weight or reach the working weight are dropped, so a
/// light working weight gets fewer warm-ups.
///
/// [bar] is the empty bar in the display [unit]; returned weights are in kg.
List<SetLog> warmupSets({
  required double workKg,
  required Unit unit,
  required bool barbell,
  required double bar,
}) {
  final work = toDisplay(workKg, unit);
  final step = weightStep(unit);
  double down(double v) => (v / step).floorToDouble() * step;

  final plan = <(double, int)>[];
  if (barbell) {
    if (work <= bar) return const [];
    plan.add((bar, 10));
    for (final (pct, reps) in const [(0.4, 5), (0.6, 3), (0.8, 2)]) {
      final w = down(work * pct);
      if (w > plan.last.$1 && w < work) plan.add((w, reps));
    }
  } else {
    for (final (pct, reps) in const [(0.5, 8), (0.75, 4)]) {
      final w = down(work * pct);
      if (w > 0 && w < work && (plan.isEmpty || w > plan.last.$1)) plan.add((w, reps));
    }
  }
  return [
    for (final (w, r) in plan) SetLog(weight: fromDisplay(w, unit), reps: r, type: SetType.warmup),
  ];
}
