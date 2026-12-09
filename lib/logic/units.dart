import '../models.dart';
import '../l10n/l10n.dart';

const double kgPerLb = 0.45359237;

double toDisplay(double kg, Unit u) => u == Unit.kg ? kg : kg / kgPerLb;
double fromDisplay(double v, Unit u) => u == Unit.kg ? v : v * kgPerLb;

/// Smallest sensible weight step in the display unit.
double weightStep(Unit u) => u == Unit.kg ? 2.5 : 5;

/// Formats a number with at most two decimals and no trailing zeros.
String fmtNum(double v) {
  final r = (v * 100).round() / 100;
  if (r == r.roundToDouble()) return r.toInt().toString();
  var s = r.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  return s;
}

String fmtWeight(double kg, Unit u, {bool withUnit = true}) =>
    withUnit ? '${fmtNum(toDisplay(kg, u))} ${u.name}' : fmtNum(toDisplay(kg, u));

/// Large volumes (e.g. 12 345 kg) shown compactly.
String fmtVolume(double kg, Unit u) {
  final v = toDisplay(kg, u);
  if (v >= 10000) return '${(v / 1000).toStringAsFixed(1)}k ${u.name}';
  return '${v.round()} ${u.name}';
}

String fmtDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  if (h > 0) return t('{0}h {1}m', [h, m.toString().padLeft(2, '0')]);
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Estimates (like a one-rep max) rounded to the nearest 0.5 so they don't
/// look more precise than they are.
String fmtEst(double kg, Unit u, {bool withUnit = true}) {
  final v = (toDisplay(kg, u) * 2).round() / 2;
  return withUnit ? '${fmtNum(v)} ${u.name}' : fmtNum(v);
}

/// Compact set text: "100×5", "W 20×10", "D 80×8 @9", "↑" on records.
String fmtSetShort(SetLog x, Unit u) {
  final kind = x.type == SetType.normal ? '' : '${x.type.code} ';
  final rpe = x.rpe == null ? '' : ' @${fmtNum(x.rpe!)}';
  return '$kind${fmtWeight(x.weight, u, withUnit: false)}×${x.reps}$rpe${x.record ? ' ↑' : ''}';
}
