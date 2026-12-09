import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/stats.dart';
import '../logic/units.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'muscle_map_screen.dart';
import 'pro_screen.dart';
import '../widgets/signature.dart';
import 'exercise_detail_screen.dart';
import 'exercise_picker.dart';
import '../l10n/l10n.dart';

/// "Progress" tab: every exercise, with your best estimated max beside the
/// ones you have trained.
class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(t('Progress')), actions: [
        IconButton(
          tooltip: t('Muscle map'),
          icon: const Icon(Icons.grid_view_rounded),
          onPressed: () async {
            if (!await requirePro(context, ProFeature.muscles) || !context.mounted) return;
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MuscleMapScreen()));
          },
        ),
        const SizedBox(width: 4),
      ]),
      body: ExerciseList(
        onSelect: (e) => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: e.id))),
        trailing: (e) {
          final r = recordsOf(s.sessionsFor(e.id));
          if (r.bestE1rm <= 0) return const SizedBox.shrink();
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fmtEst(r.bestE1rm, s.unit), style: display(15)),
              MonoLabel(t('Est. max'), size: 9),
            ],
          );
        },
      ),
    );
  }
}
