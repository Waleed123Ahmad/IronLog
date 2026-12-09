// Core data model for IronLog. All weights are stored in kilograms; the UI
// converts to the user's display unit.

import 'l10n/l10n.dart';

enum Unit { kg, lb }

int _idCounter = 0;
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_idCounter++).toRadixString(36)}';

class Exercise {
  final String id;
  String name;
  String muscle;
  String equipment;
  final bool custom;

  Exercise({
    required this.id,
    required this.name,
    required this.muscle,
    required this.equipment,
    this.custom = false,
  });

  /// The name to show: built-in names are translated, typed names are not.
  String get label => custom ? name : exerciseName(name);

  /// Muscle group and equipment in the current language.
  String get muscleLabel => t(muscle);
  String get equipmentLabel => t(equipment);

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'muscle': muscle, 'equipment': equipment};

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'],
        name: j['name'],
        muscle: j['muscle'] ?? 'Other',
        equipment: j['equipment'] ?? 'Other',
        custom: true,
      );
}

/// Kind of set. Warm-ups never count towards records, volume or progression.
enum SetType {
  normal('', 'Working set'),
  warmup('W', 'Warm-up'),
  drop('D', 'Drop set'),
  failure('F', 'To failure');

  const SetType(this.code, this._label);

  /// One-letter code, as Strong writes it in its "Set Order" column.
  final String code;
  final String _label;
  String get label => t(_label);

  static SetType fromCode(String? c) => switch (c?.trim().toUpperCase()) {
        'W' || 'WARMUP' || 'WARM-UP' || 'WARM_UP' => SetType.warmup,
        'D' || 'DROP' || 'DROPSET' || 'DROP SET' => SetType.drop,
        'F' || 'FAILURE' => SetType.failure,
        _ => SetType.normal,
      };
}

class SetLog {
  double weight; // kg
  int reps;
  bool done;
  bool record; // set flagged as a new personal record when ticked
  SetType type;
  double? rpe; // 6–10 in half steps; reps in reserve = 10 - rpe

  SetLog({
    this.weight = 0,
    this.reps = 0,
    this.done = false,
    this.record = false,
    this.type = SetType.normal,
    this.rpe,
  });

  /// Working sets count for stats; warm-ups don't.
  bool get isWorking => type != SetType.warmup;

  /// A copy for the next set: same load and kind, not ticked. A warm-up's
  /// copy becomes a working set.
  SetLog copy() =>
      SetLog(weight: weight, reps: reps, type: type == SetType.warmup ? SetType.normal : type);

  Map<String, dynamic> toJson() => {
        'w': weight,
        'r': reps,
        if (done) 'd': 1,
        if (record) 'pr': 1,
        if (type != SetType.normal) 't': type.code,
        if (rpe != null) 'rpe': rpe,
      };

  factory SetLog.fromJson(Map<String, dynamic> j) => SetLog(
        weight: (j['w'] as num).toDouble(),
        reps: (j['r'] as num).toInt(),
        done: j['d'] == 1,
        record: j['pr'] == 1,
        type: SetType.fromCode(j['t']),
        rpe: (j['rpe'] as num?)?.toDouble(),
      );
}

/// "RPE 8 · 2 in reserve" style label.
String rpeLabel(double rpe) {
  final r = rpe == rpe.roundToDouble() ? '${rpe.round()}' : '$rpe';
  final rir = 10 - rpe;
  final rirText = rir == rir.roundToDouble() ? '${rir.round()}' : '$rir';
  return t('RPE {0} · {1} in reserve', [r, rirText]);
}

class WorkoutExercise {
  final String exerciseId;
  final List<SetLog> sets;
  int restSec;

  /// Superset id. Neighbouring exercises with the same id are done back to
  /// back, and rest starts after the last one in the group.
  String? group;

  WorkoutExercise({required this.exerciseId, required this.sets, this.restSec = 120, this.group});

  /// Ticked working sets (no warm-ups): what stats, records and history use.
  Iterable<SetLog> get doneSets => sets.where((s) => s.done && s.isWorking);

  /// Every ticked set, warm-ups included.
  Iterable<SetLog> get loggedSets => sets.where((s) => s.done);

  Map<String, dynamic> toJson() => {
        'ex': exerciseId,
        'rest': restSec,
        if (group != null) 'g': group,
        'sets': sets.map((s) => s.toJson()).toList(),
      };

  factory WorkoutExercise.fromJson(Map<String, dynamic> j) => WorkoutExercise(
        exerciseId: j['ex'],
        restSec: (j['rest'] as num?)?.toInt() ?? 120,
        group: j['g'],
        sets: (j['sets'] as List).map((s) => SetLog.fromJson(s)).toList(),
      );
}

/// Tidies superset ids after a remove or reorder: each run of neighbouring
/// exercises sharing an id keeps one id of its own, and an exercise left on
/// its own leaves the superset. Works on workouts and routines alike.
void normalizeGroups<T>(List<T> items, String? Function(T) get, void Function(T, String?) set) {
  final used = <String>{};
  var i = 0;
  while (i < items.length) {
    final g = get(items[i]);
    var j = i + 1;
    while (g != null && j < items.length && get(items[j]) == g) {
      j++;
    }
    if (g != null) {
      if (j - i < 2) {
        set(items[i], null);
      } else if (!used.add(g)) {
        final fresh = newId();
        used.add(fresh);
        for (var k = i; k < j; k++) {
          set(items[k], fresh);
        }
      }
    }
    i = j;
  }
}

/// Index range [start, end) of the superset run containing [index], or just
/// [index] itself when it is not in a superset.
(int, int) groupRun<T>(List<T> items, int index, String? Function(T) get) {
  final g = get(items[index]);
  if (g == null) return (index, index + 1);
  var a = index, b = index + 1;
  while (a > 0 && get(items[a - 1]) == g) {
    a--;
  }
  while (b < items.length && get(items[b]) == g) {
    b++;
  }
  return (a, b);
}

class Workout {
  final String id;
  String name;
  String? routineId;
  DateTime start;
  DateTime? end;
  DateTime? lastSetAt; // when a set was last ticked (to end forgotten workouts sensibly)
  String? note; // how the session went, in the lifter's words
  final List<WorkoutExercise> exercises;

  Workout({
    required this.id,
    required this.name,
    this.routineId,
    required this.start,
    this.end,
    this.lastSetAt,
    this.note,
    required this.exercises,
  });

  /// Left open long after the last set (e.g. forgot to tap Finish).
  bool get looksForgotten =>
      lastSetAt != null && DateTime.now().difference(lastSetAt!) > const Duration(hours: 2);

  Duration get duration => (end ?? DateTime.now()).difference(start);

  double get volume => exercises.fold(
      0, (t, e) => t + e.doneSets.fold(0.0, (a, s) => a + s.weight * s.reps));

  /// Ticked working sets.
  int get doneSetCount => exercises.fold(0, (t, e) => t + e.doneSets.length);

  /// Ticked sets including warm-ups.
  int get loggedSetCount => exercises.fold(0, (t, e) => t + e.loggedSets.length);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (routineId != null) 'routine': routineId,
        'start': start.toIso8601String(),
        if (end != null) 'end': end!.toIso8601String(),
        if (lastSetAt != null && end == null) 'ls': lastSetAt!.toIso8601String(),
        if (note != null && note!.isNotEmpty) 'n': note,
        'ex': exercises.map((e) => e.toJson()).toList(),
      };

  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
        id: j['id'],
        name: j['name'],
        routineId: j['routine'],
        start: DateTime.parse(j['start']),
        end: j['end'] == null ? null : DateTime.parse(j['end']),
        lastSetAt: j['ls'] == null ? null : DateTime.parse(j['ls']),
        note: j['n'],
        exercises:
            (j['ex'] as List).map((e) => WorkoutExercise.fromJson(e)).toList(),
      );
}

class RoutineExercise {
  String exerciseId;
  int sets;
  int reps;
  int restSec;
  double increment; // kg added after a successful session (auto-progression)
  double? workingWeight; // kg, next session's target when auto-progressing
  int fails;
  String? group; // superset id, as on [WorkoutExercise.group]

  RoutineExercise({
    required this.exerciseId,
    this.sets = 3,
    this.reps = 8,
    this.restSec = 120,
    this.increment = 2.5,
    this.workingWeight,
    this.fails = 0,
    this.group,
  });

  Map<String, dynamic> toJson() => {
        'ex': exerciseId,
        'sets': sets,
        'reps': reps,
        'rest': restSec,
        'inc': increment,
        if (workingWeight != null) 'ww': workingWeight,
        'fails': fails,
        if (group != null) 'g': group,
      };

  factory RoutineExercise.fromJson(Map<String, dynamic> j) => RoutineExercise(
        exerciseId: j['ex'],
        sets: j['sets'],
        reps: j['reps'],
        restSec: j['rest'] ?? 120,
        increment: (j['inc'] as num?)?.toDouble() ?? 2.5,
        workingWeight: (j['ww'] as num?)?.toDouble(),
        fails: j['fails'] ?? 0,
        group: j['g'],
      );
}

class Routine {
  final String id;
  String name;
  bool autoProgress;
  final List<RoutineExercise> exercises;

  Routine({
    required this.id,
    required this.name,
    this.autoProgress = false,
    required this.exercises,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'auto': autoProgress,
        'ex': exercises.map((e) => e.toJson()).toList(),
      };

  factory Routine.fromJson(Map<String, dynamic> j) => Routine(
        id: j['id'],
        name: j['name'],
        autoProgress: j['auto'] ?? false,
        exercises:
            (j['ex'] as List).map((e) => RoutineExercise.fromJson(e)).toList(),
      );
}

class Settings {
  Unit unit;
  int defaultRestSec;
  int weeklyGoal;
  bool keepAwake;
  String accent; // theme accent id (Pro)
  String lang; // 'en', 'ar', 'tr', or '' to follow the phone
  bool onboarded;
  double barKg;
  double barLb;
  List<double> platesKg;
  List<double> platesLb;

  Settings({
    this.unit = Unit.kg,
    this.defaultRestSec = 120,
    this.weeklyGoal = 4,
    this.keepAwake = true,
    this.accent = 'lime',
    this.lang = '',
    this.onboarded = false,
    this.barKg = 20,
    this.barLb = 45,
    List<double>? platesKg,
    List<double>? platesLb,
  })  : platesKg = platesKg ?? [25, 20, 15, 10, 5, 2.5, 1.25],
        platesLb = platesLb ?? [45, 35, 25, 10, 5, 2.5];

  Map<String, dynamic> toJson() => {
        'unit': unit.name,
        'rest': defaultRestSec,
        'goal': weeklyGoal,
        'awake': keepAwake,
        'accent': accent,
        'lang': lang,
        'onboarded': onboarded,
        'barKg': barKg,
        'barLb': barLb,
        'platesKg': platesKg,
        'platesLb': platesLb,
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        unit: j['unit'] == 'lb' ? Unit.lb : Unit.kg,
        defaultRestSec: j['rest'] ?? 120,
        weeklyGoal: j['goal'] ?? 4,
        keepAwake: j['awake'] ?? true,
        accent: j['accent'] ?? 'lime',
        lang: j['lang'] ?? '',
        // Data saved before onboarding existed belongs to a returning user.
        onboarded: j['onboarded'] ?? true,
        barKg: (j['barKg'] as num?)?.toDouble() ?? 20,
        barLb: (j['barLb'] as num?)?.toDouble() ?? 45,
        platesKg: (j['platesKg'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList(),
        platesLb: (j['platesLb'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList(),
      );
}
