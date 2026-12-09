/// Result of loading a barbell for a target weight.
class PlateResult {
  /// Plates for ONE side of the bar, heaviest first.
  final List<double> perSide;

  /// Total weight actually loaded (bar + both sides).
  final double achieved;

  /// target - achieved (0 when exact).
  final double remainder;

  const PlateResult(this.perSide, this.achieved, this.remainder);

  bool get exact => remainder.abs() < 1e-6;
}

/// Greedy plate calculation. Assumes an unlimited number of pairs of each
/// plate, which is how a normal gym works. All values share one unit.
PlateResult calcPlates(double target, double bar, List<double> plates) {
  if (target <= bar) return PlateResult(const [], bar, target - bar);
  final sorted = [...plates]..sort((a, b) => b.compareTo(a));
  var side = (target - bar) / 2;
  final out = <double>[];
  for (final p in sorted) {
    if (p <= 0) continue;
    while (side + 1e-9 >= p) {
      out.add(p);
      side -= p;
    }
  }
  final achieved = bar + 2 * out.fold(0.0, (a, b) => a + b);
  return PlateResult(out, achieved, target - achieved);
}
