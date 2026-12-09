import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/templates.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'pro_screen.dart';
import '../l10n/l10n.dart';

/// Built-in programs whose weights progress automatically.
class ProgramsScreen extends StatelessWidget {
  const ProgramsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(t('Programs'), style: display(24))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 24),
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(6, 0, 6, 12),
            child: Text(
              t('Follow a proven plan and IronLog sets your next weights for you. Starting weights come from your history when you have it.'),
              style: TextStyle(color: Palette.mute, height: 1.4),
            ),
          ),
          for (final p in programTemplates)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: display(20)),
                  const SizedBox(height: 4),
                  MonoLabel(t('{0} workouts · auto ↑', [p.build().length]), color: Palette.mint),
                  const SizedBox(height: 8),
                  Text(p.description, style: const TextStyle(color: Palette.mute, height: 1.4)),
                  const SizedBox(height: 10),
                  for (final r in p.build())
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${r.name}: ${r.exercises.map((e) => '${s.exercise(e.exerciseId).label.replaceAll(RegExp(r' \(.*\)$'), '')} ${e.sets}×${e.reps}').join(', ')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        if (!await requirePro(context, ProFeature.programs) || !context.mounted) return;
                        final created = context.read<AppState>().addProgram(p);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(t('Added {0} routines. {1} is up first.', [created.length, created.first.name]))));
                        Navigator.of(context).pop();
                      },
                      child: Text(t('Add to my routines')),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
