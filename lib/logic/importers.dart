import 'package:intl/intl.dart';

import '../models.dart';
import 'csv.dart';
import 'units.dart';

class ImportResult {
  final String source;
  final List<Workout> workouts;
  ImportResult(this.source, this.workouts);
  int get setCount => workouts.fold(0, (t, w) => t + w.doneSetCount);
}

class ImportException implements Exception {
  final String message;
  ImportException(this.message);
  @override
  String toString() => message;
}

/// Reads a Strong, Hevy or IronLog CSV export and returns workouts.
///
/// [resolveExercise] maps an exercise name from the file to an exercise id
/// (creating a custom exercise when needed). [assumedUnit] is used when the
/// file does not say which unit its weights are in (Strong exports in the
/// user's own unit).
ImportResult importWorkoutCsv(
  String text, {
  required String Function(String name) resolveExercise,
  Unit assumedUnit = Unit.kg,
}) {
  final rows = parseCsv(text);
  if (rows.length < 2) throw ImportException('The file has no workout rows.');
  final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
  int col(List<String> names) {
    for (final n in names) {
      final i = header.indexOf(n);
      if (i >= 0) return i;
    }
    return -1;
  }

  final isHevy = header.contains('exercise_title');
  final String source;
  final int cDate, cName, cExercise, cWeight, cReps, cEnd, cDuration, cSetType;
  final int cRpe = col(['rpe']);
  final int cWorkoutNote = col(['workout notes', 'description']);
  final int cSuperset = col(['superset_id']);
  Unit unit = assumedUnit;

  if (isHevy) {
    source = 'Hevy';
    cDate = col(['start_time']);
    cEnd = col(['end_time']);
    cName = col(['title']);
    cExercise = col(['exercise_title']);
    cSetType = col(['set_type']);
    cReps = col(['reps']);
    cDuration = -1;
    final kgCol = col(['weight_kg']);
    final lbCol = col(['weight_lbs', 'weight_lb']);
    cWeight = kgCol >= 0 ? kgCol : lbCol;
    unit = kgCol >= 0 ? Unit.kg : Unit.lb;
  } else if (header.contains('exercise name')) {
    cDate = col(['date']);
    cEnd = -1;
    cName = col(['workout name']);
    cExercise = col(['exercise name']);
    cSetType = col(['set order']);
    cReps = col(['reps']);
    cDuration = col(['duration']);
    cWeight = header.indexWhere((h) => h.startsWith('weight'));
    final wh = cWeight >= 0 ? header[cWeight] : '';
    if (wh.contains('kg')) unit = Unit.kg;
    if (wh.contains('lb')) unit = Unit.lb;
    source = header.contains('weight (kg)') && !header.contains('distance') ? 'IronLog' : 'Strong';
  } else {
    throw ImportException(
        'Not a Strong or Hevy export. Expected an "Exercise Name" or "exercise_title" column.');
  }
  if ([cDate, cExercise, cReps, cWeight].any((c) => c < 0)) {
    throw ImportException('The $source file is missing a required column.');
  }

  final byKey = <String, Workout>{};
  final order = <String>[];
  for (final r in rows.skip(1)) {
    String at(int c) => c >= 0 && c < r.length ? r[c].trim() : '';
    final dateRaw = at(cDate);
    if (dateRaw.isEmpty) continue;
    // Strong writes rest-timer and note rows; real sets have a number, or
    // W / D / F for warm-up, drop and failure sets.
    final setOrder = at(cSetType);
    final SetType type;
    if (isHevy) {
      type = SetType.fromCode(setOrder);
    } else if (cSetType < 0 || int.tryParse(setOrder) != null) {
      type = SetType.normal;
    } else if (const {'W', 'D', 'F'}.contains(setOrder.toUpperCase())) {
      type = SetType.fromCode(setOrder);
    } else {
      continue;
    }
    final rpe = double.tryParse(at(cRpe).replaceAll(',', '.'));
    final reps = double.tryParse(at(cReps).replaceAll(',', '.'))?.round() ?? 0;
    final weight = double.tryParse(at(cWeight).replaceAll(',', '.')) ?? 0;
    if (reps <= 0) continue; // cardio/timed rows are not strength sets
    final start = _parseDate(dateRaw);
    if (start == null) continue;
    final name = at(cName).isEmpty ? 'Workout' : at(cName);
    final key = '${start.toIso8601String()}|$name';
    final w = byKey.putIfAbsent(key, () {
      order.add(key);
      DateTime? end = cEnd >= 0 ? _parseDate(at(cEnd)) : null;
      final dur = cDuration >= 0 ? _parseDuration(at(cDuration)) : null;
      if (end == null && dur != null) end = start.add(dur);
      final note = at(cWorkoutNote);
      return Workout(
        id: newId(),
        name: name,
        start: start,
        end: end ?? start.add(const Duration(hours: 1)),
        note: note.isEmpty ? null : note,
        exercises: [],
      );
    });
    final exId = resolveExercise(at(cExercise));
    var we = w.exercises.isNotEmpty && w.exercises.last.exerciseId == exId
        ? w.exercises.last
        : null;
    if (we == null) {
      final ss = at(cSuperset);
      we = WorkoutExercise(exerciseId: exId, sets: [], group: ss.isEmpty ? null : 'hevy-$ss');
      w.exercises.add(we);
    }
    we.sets.add(SetLog(
      weight: fromDisplay(weight, unit),
      reps: reps,
      done: true,
      type: type,
      rpe: rpe != null && rpe >= 1 && rpe <= 10 ? rpe : null,
    ));
  }
  for (final w in byKey.values) {
    normalizeGroups<WorkoutExercise>(w.exercises, (e) => e.group, (e, g) => e.group = g);
  }
  final workouts = order.map((k) => byKey[k]!).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  if (workouts.isEmpty) throw ImportException('No sets were found in the file.');
  return ImportResult(source, workouts);
}

final _hevyFormat = DateFormat('d MMM yyyy, HH:mm', 'en_US');

DateTime? _parseDate(String s) {
  if (s.isEmpty) return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso;
  try {
    return _hevyFormat.parseLoose(s);
  } catch (_) {
    return null;
  }
}

Duration? _parseDuration(String s) {
  final h = RegExp(r'(\d+)\s*h').firstMatch(s);
  final m = RegExp(r'(\d+)\s*m').firstMatch(s);
  if (h == null && m == null) {
    final secs = int.tryParse(s);
    return secs == null ? null : Duration(seconds: secs);
  }
  return Duration(
      hours: int.parse(h?.group(1) ?? '0'),
      minutes: int.parse(m?.group(1) ?? '0'));
}

/// IronLog's own CSV export (Strong-compatible column names, kg weights).
String exportWorkoutCsv(List<Workout> history, String Function(String id) name) {
  final fmt = DateFormat('yyyy-MM-dd HH:mm:ss');
  final rows = <List<Object?>>[
    ['Date', 'Workout Name', 'Duration', 'Exercise Name', 'Set Order', 'Weight (kg)', 'Reps', 'RPE', 'Workout Notes'],
  ];
  for (final w in history) {
    final mins = w.duration.inMinutes;
    for (final e in w.exercises) {
      var i = 0;
      for (final s in e.loggedSets) {
        rows.add([
          fmt.format(w.start),
          w.name,
          '${mins ~/ 60}h ${mins % 60}m',
          name(e.exerciseId),
          // Strong's convention: working sets numbered, others by letter.
          s.type == SetType.normal ? ++i : s.type.code,
          fmtNum(s.weight),
          s.reps,
          s.rpe == null ? '' : fmtNum(s.rpe!),
          w.note ?? '',
        ]);
      }
    }
  }
  return toCsv(rows);
}
