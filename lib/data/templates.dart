import '../l10n/l10n.dart';
import '../models.dart';

RoutineExercise _re(String id, int sets, int reps,
        {int rest = 120, double inc = 2.5}) =>
    RoutineExercise(exerciseId: id, sets: sets, reps: reps, restSec: rest, increment: inc);

/// Starter routines created on first launch so "today" is never empty.
List<Routine> starterRoutines() => [
      Routine(id: newId(), name: t('Push Day'), exercises: [
        _re('bench-press-barbell', 3, 8, rest: 150),
        _re('overhead-press-dumbbell', 3, 10),
        _re('incline-bench-press-dumbbell', 3, 10),
        _re('lateral-raise-dumbbell', 3, 15, rest: 60),
        _re('triceps-rope-pushdown-cable', 3, 12, rest: 60),
      ]),
      Routine(id: newId(), name: t('Pull Day'), exercises: [
        _re('pull-up-bodyweight', 3, 8, rest: 150),
        _re('bent-over-row-barbell', 3, 8, rest: 150),
        _re('lat-pulldown-cable', 3, 12),
        _re('face-pull-cable', 3, 15, rest: 60),
        _re('bicep-curl-dumbbell', 3, 12, rest: 60),
      ]),
      Routine(id: newId(), name: t('Leg Day'), exercises: [
        _re('squat-barbell', 3, 6, rest: 180),
        _re('romanian-deadlift-barbell', 3, 8, rest: 150),
        _re('leg-press-machine', 3, 12),
        _re('lying-leg-curl-machine', 3, 12, rest: 60),
        _re('standing-calf-raise-machine', 3, 15, rest: 60),
      ]),
    ];

/// A built-in program: a list of routines that progress automatically.
class ProgramTemplate {
  final String _name;
  final String _description;
  final List<Routine> Function() build;
  const ProgramTemplate(this._name, this._description, this.build);

  String get name => t(_name);
  String get description => t(_description);
}

final List<ProgramTemplate> programTemplates = [
  ProgramTemplate(
    'Beginner Linear Progression',
    'Alternate Workout A and B, three days a week. Hit every set and rep and the weight goes up next time (+2.5 kg upper body, +5 kg lower body). Miss three sessions in a row and it drops 10% so you can build back up.',
    () => [
      Routine(id: newId(), name: t('LP - Workout A'), autoProgress: true, exercises: [
        _re('squat-barbell', 3, 5, rest: 180, inc: 5),
        _re('bench-press-barbell', 3, 5, rest: 180),
        _re('bent-over-row-barbell', 3, 5, rest: 150),
      ]),
      Routine(id: newId(), name: t('LP - Workout B'), autoProgress: true, exercises: [
        _re('squat-barbell', 3, 5, rest: 180, inc: 5),
        _re('overhead-press-barbell', 3, 5, rest: 180),
        _re('deadlift-barbell', 1, 5, rest: 180, inc: 5),
      ]),
    ],
  ),
  ProgramTemplate(
    'Upper / Lower (4 days)',
    'Four days a week: two upper-body and two lower-body sessions with moderate reps. Weights go up automatically when you hit all your reps.',
    () => [
      Routine(id: newId(), name: t('UL - Upper 1'), autoProgress: true, exercises: [
        _re('bench-press-barbell', 4, 6, rest: 180),
        _re('bent-over-row-barbell', 4, 6, rest: 150),
        _re('overhead-press-dumbbell', 3, 10),
        _re('lat-pulldown-cable', 3, 10),
        _re('bicep-curl-dumbbell', 3, 12, rest: 60, inc: 1),
      ]),
      Routine(id: newId(), name: t('UL - Lower 1'), autoProgress: true, exercises: [
        _re('squat-barbell', 4, 6, rest: 180, inc: 5),
        _re('romanian-deadlift-barbell', 3, 8, rest: 150, inc: 5),
        _re('leg-press-machine', 3, 10, inc: 5),
        _re('standing-calf-raise-machine', 3, 12, rest: 60),
      ]),
      Routine(id: newId(), name: t('UL - Upper 2'), autoProgress: true, exercises: [
        _re('overhead-press-barbell', 4, 6, rest: 180),
        _re('pull-up-weighted', 4, 6, rest: 150),
        _re('incline-bench-press-dumbbell', 3, 10),
        _re('seated-row-cable', 3, 10),
        _re('triceps-rope-pushdown-cable', 3, 12, rest: 60),
      ]),
      Routine(id: newId(), name: t('UL - Lower 2'), autoProgress: true, exercises: [
        _re('deadlift-barbell', 3, 5, rest: 180, inc: 5),
        _re('front-squat-barbell', 3, 8, rest: 150, inc: 5),
        _re('lying-leg-curl-machine', 3, 10),
        _re('hanging-leg-raise-bodyweight', 3, 12, rest: 60, inc: 0),
      ]),
    ],
  ),
];
