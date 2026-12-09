import '../models.dart';

/// Bundled, offline exercise library. Names follow the "Name (Equipment)"
/// convention used by Strong and Hevy so imported history matches up.
const Map<String, List<String>> _library = {
  'Chest': [
    'Bench Press (Barbell)', 'Bench Press (Dumbbell)', 'Bench Press (Smith Machine)',
    'Incline Bench Press (Barbell)', 'Incline Bench Press (Dumbbell)',
    'Incline Bench Press (Smith Machine)', 'Decline Bench Press (Barbell)',
    'Decline Bench Press (Dumbbell)', 'Close Grip Bench Press (Barbell)',
    'Floor Press (Barbell)', 'Floor Press (Dumbbell)', 'Chest Press (Machine)',
    'Incline Chest Press (Machine)', 'Chest Fly (Dumbbell)', 'Incline Chest Fly (Dumbbell)',
    'Chest Fly (Machine)', 'Cable Crossover (Cable)', 'Low Cable Fly (Cable)',
    'High Cable Fly (Cable)', 'Push Up (Bodyweight)', 'Incline Push Up (Bodyweight)',
    'Decline Push Up (Bodyweight)', 'Chest Dip (Bodyweight)', 'Chest Dip (Weighted)',
    'Pullover (Dumbbell)', 'Svend Press (Plate)', 'Landmine Press (Barbell)',
  ],
  'Back': [
    'Deadlift (Barbell)', 'Deadlift (Trap Bar)', 'Sumo Deadlift (Barbell)',
    'Rack Pull (Barbell)', 'Bent Over Row (Barbell)', 'Pendlay Row (Barbell)',
    'Bent Over Row (Dumbbell)', 'Single Arm Row (Dumbbell)', 'Chest Supported Row (Dumbbell)',
    'T Bar Row (Barbell)', 'Seal Row (Barbell)', 'Seated Row (Cable)',
    'Seated Row (Machine)', 'Single Arm Row (Cable)', 'Lat Pulldown (Cable)',
    'Close Grip Lat Pulldown (Cable)', 'Single Arm Lat Pulldown (Cable)',
    'Lat Pulldown (Machine)', 'Pull Up (Bodyweight)', 'Pull Up (Weighted)',
    'Pull Up (Assisted)', 'Chin Up (Bodyweight)', 'Chin Up (Weighted)',
    'Inverted Row (Bodyweight)', 'Straight Arm Pulldown (Cable)', 'Back Extension (Bodyweight)',
    'Back Extension (Weighted)', 'Good Morning (Barbell)', 'Shrug (Barbell)',
    'Shrug (Dumbbell)', 'Shrug (Trap Bar)', 'Face Pull (Cable)',
  ],
  'Shoulders': [
    'Overhead Press (Barbell)', 'Seated Overhead Press (Barbell)', 'Push Press (Barbell)',
    'Overhead Press (Dumbbell)', 'Seated Overhead Press (Dumbbell)', 'Arnold Press (Dumbbell)',
    'Shoulder Press (Machine)', 'Overhead Press (Smith Machine)', 'Lateral Raise (Dumbbell)',
    'Lateral Raise (Cable)', 'Lateral Raise (Machine)', 'Front Raise (Dumbbell)',
    'Front Raise (Cable)', 'Front Raise (Plate)', 'Rear Delt Fly (Dumbbell)',
    'Reverse Fly (Machine)', 'Reverse Fly (Cable)', 'Upright Row (Barbell)',
    'Upright Row (Cable)', 'Handstand Push Up (Bodyweight)', 'Pike Push Up (Bodyweight)',
    'Y Raise (Dumbbell)',
  ],
  'Biceps': [
    'Bicep Curl (Barbell)', 'Bicep Curl (EZ Bar)', 'Bicep Curl (Dumbbell)',
    'Bicep Curl (Cable)', 'Bicep Curl (Machine)', 'Hammer Curl (Dumbbell)',
    'Hammer Curl (Cable)', 'Incline Curl (Dumbbell)', 'Preacher Curl (EZ Bar)',
    'Preacher Curl (Dumbbell)', 'Preacher Curl (Machine)', 'Concentration Curl (Dumbbell)',
    'Spider Curl (Dumbbell)', 'Reverse Curl (Barbell)', 'Drag Curl (Barbell)',
    'Bayesian Curl (Cable)', 'Zottman Curl (Dumbbell)',
  ],
  'Triceps': [
    'Triceps Pushdown (Cable)', 'Triceps Rope Pushdown (Cable)', 'Overhead Triceps Extension (Cable)',
    'Overhead Triceps Extension (Dumbbell)', 'Skullcrusher (EZ Bar)', 'Skullcrusher (Dumbbell)',
    'Triceps Kickback (Dumbbell)', 'Triceps Kickback (Cable)', 'Triceps Dip (Bodyweight)',
    'Triceps Dip (Weighted)', 'Triceps Dip (Machine)', 'Bench Dip (Bodyweight)',
    'JM Press (Barbell)', 'Diamond Push Up (Bodyweight)', 'Triceps Extension (Machine)',
  ],
  'Quads': [
    'Squat (Barbell)', 'Front Squat (Barbell)', 'High Bar Squat (Barbell)',
    'Low Bar Squat (Barbell)', 'Pause Squat (Barbell)', 'Box Squat (Barbell)',
    'Squat (Smith Machine)', 'Goblet Squat (Dumbbell)', 'Goblet Squat (Kettlebell)',
    'Hack Squat (Machine)', 'Pendulum Squat (Machine)', 'Leg Press (Machine)',
    'Single Leg Press (Machine)', 'Leg Extension (Machine)', 'Bulgarian Split Squat (Dumbbell)',
    'Bulgarian Split Squat (Barbell)', 'Split Squat (Dumbbell)', 'Lunge (Barbell)',
    'Lunge (Dumbbell)', 'Walking Lunge (Dumbbell)', 'Reverse Lunge (Dumbbell)',
    'Step Up (Dumbbell)', 'Sissy Squat (Bodyweight)', 'Belt Squat (Machine)',
    'Air Squat (Bodyweight)', 'Pistol Squat (Bodyweight)', 'Wall Sit (Bodyweight)',
  ],
  'Hamstrings': [
    'Romanian Deadlift (Barbell)', 'Romanian Deadlift (Dumbbell)', 'Stiff Leg Deadlift (Barbell)',
    'Single Leg Romanian Deadlift (Dumbbell)', 'Lying Leg Curl (Machine)', 'Seated Leg Curl (Machine)',
    'Standing Leg Curl (Machine)', 'Nordic Hamstring Curl (Bodyweight)', 'Glute Ham Raise (Bodyweight)',
    'Leg Curl (Dumbbell)', 'Kettlebell Swing (Kettlebell)', 'Cable Pull Through (Cable)',
  ],
  'Glutes': [
    'Hip Thrust (Barbell)', 'Hip Thrust (Machine)', 'Hip Thrust (Smith Machine)',
    'Glute Bridge (Barbell)', 'Glute Bridge (Bodyweight)', 'Single Leg Hip Thrust (Bodyweight)',
    'Cable Kickback (Cable)', 'Glute Kickback (Machine)', 'Hip Abduction (Machine)',
    'Hip Adduction (Machine)', 'Cable Hip Abduction (Cable)', 'Frog Pump (Bodyweight)',
    'Sumo Squat (Dumbbell)', 'Curtsy Lunge (Dumbbell)',
  ],
  'Calves': [
    'Standing Calf Raise (Machine)', 'Standing Calf Raise (Smith Machine)',
    'Standing Calf Raise (Dumbbell)', 'Seated Calf Raise (Machine)', 'Calf Press (Machine)',
    'Single Leg Calf Raise (Bodyweight)', 'Donkey Calf Raise (Machine)', 'Tibialis Raise (Bodyweight)',
  ],
  'Core': [
    'Plank (Bodyweight)', 'Side Plank (Bodyweight)', 'Crunch (Bodyweight)', 'Crunch (Machine)',
    'Cable Crunch (Cable)', 'Decline Crunch (Bodyweight)', 'Sit Up (Bodyweight)',
    'Hanging Leg Raise (Bodyweight)', 'Hanging Knee Raise (Bodyweight)', 'Lying Leg Raise (Bodyweight)',
    'Captain\'s Chair Leg Raise (Bodyweight)', 'Ab Wheel Rollout (Bodyweight)', 'Russian Twist (Bodyweight)',
    'Russian Twist (Weighted)', 'Pallof Press (Cable)', 'Woodchopper (Cable)', 'Dead Bug (Bodyweight)',
    'Bicycle Crunch (Bodyweight)', 'Mountain Climber (Bodyweight)', 'Hollow Hold (Bodyweight)',
    'V Up (Bodyweight)', 'Toes To Bar (Bodyweight)', 'Dragon Flag (Bodyweight)', 'Landmine Rotation (Barbell)',
  ],
  'Forearms': [
    'Wrist Curl (Barbell)', 'Wrist Curl (Dumbbell)', 'Reverse Wrist Curl (Barbell)',
    'Reverse Wrist Curl (Dumbbell)', 'Farmer\'s Walk (Dumbbell)', 'Farmer\'s Walk (Trap Bar)',
    'Dead Hang (Bodyweight)', 'Plate Pinch (Plate)', 'Wrist Roller (Other)',
  ],
  'Full Body': [
    'Power Clean (Barbell)', 'Hang Clean (Barbell)', 'Clean and Jerk (Barbell)',
    'Snatch (Barbell)', 'Hang Snatch (Barbell)', 'Clean and Press (Barbell)', 'Thruster (Barbell)',
    'Thruster (Dumbbell)', 'Burpee (Bodyweight)', 'Turkish Get Up (Kettlebell)',
    'Kettlebell Clean (Kettlebell)', 'Kettlebell Snatch (Kettlebell)', 'Sled Push (Other)',
    'Sled Pull (Other)', 'Sandbag Carry (Other)', 'Atlas Stone (Other)', 'Tire Flip (Other)',
    'Man Maker (Dumbbell)', 'Box Jump (Bodyweight)', 'Wall Ball (Other)',
  ],
  'Cardio': [
    'Running (Treadmill)', 'Cycling (Machine)', 'Rowing (Machine)', 'Elliptical (Machine)',
    'Stair Climber (Machine)', 'Jump Rope (Other)', 'Battle Ropes (Other)', 'Assault Bike (Machine)',
    'Ski Erg (Machine)',
  ],
};

String slugify(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9]+"), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

final List<Exercise> bundledExercises = [
  for (final entry in _library.entries)
    for (final name in entry.value)
      Exercise(
        id: slugify(name),
        name: name,
        muscle: entry.key,
        equipment: RegExp(r'\(([^)]+)\)$').firstMatch(name)?.group(1) ?? 'Other',
      ),
];

const List<String> muscleGroups = [
  'Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps', 'Quads', 'Hamstrings',
  'Glutes', 'Calves', 'Core', 'Forearms', 'Full Body', 'Cardio', 'Other',
];
