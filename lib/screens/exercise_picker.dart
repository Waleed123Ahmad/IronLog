import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/exercise_library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../l10n/l10n.dart';

/// Opens the exercise picker and returns the chosen exercise id.
Future<String?> pickExercise(BuildContext context) => Navigator.of(context)
    .push<String>(MaterialPageRoute(builder: (_) => const ExercisePickerScreen()));

class ExercisePickerScreen extends StatelessWidget {
  const ExercisePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('Add exercise'))),
      body: ExerciseList(onSelect: (e) => Navigator.of(context).pop(e.id)),
    );
  }
}

/// Searchable, filterable list of every exercise (bundled + custom).
class ExerciseList extends StatefulWidget {
  const ExerciseList({super.key, required this.onSelect, this.trailing});
  final void Function(Exercise) onSelect;
  final Widget Function(Exercise)? trailing;

  @override
  State<ExerciseList> createState() => _ExerciseListState();
}

class _ExerciseListState extends State<ExerciseList> {
  String _q = '';
  String? _muscle;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final used = s.usedExerciseIds;
    final words = _q.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final list = s.allExercises.where((e) {
      if (_muscle != null && e.muscle != _muscle) return false;
      final n = '${e.name} ${e.label}'.toLowerCase();
      return words.every(n.contains);
    }).toList()
      // Exercises you have done float to the top.
      ..sort((a, b) {
        final ua = used.contains(a.id) ? 0 : 1, ub = used.contains(b.id) ? 0 : 1;
        return ua != ub ? ua - ub : a.label.compareTo(b.label);
      });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 4),
          child: TextField(
            decoration: InputDecoration(
                prefixIcon: Icon(Icons.search), hintText: t('Search exercises')),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              for (final m in [null, ...muscleGroups])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(t(m ?? 'All')),
                    selected: _muscle == m,
                    onSelected: (_) => setState(() => _muscle = m),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length + 1,
            itemBuilder: (context, i) {
              if (i == list.length) {
                return ListTile(
                  leading: Icon(Icons.add_circle_outline, color: accent),
                  title: Text(_q.trim().isEmpty ? t('Create custom exercise') : t('Create "{0}"', [_q.trim()])),
                  onTap: () async {
                    final ex = await createExerciseDialog(context, _q.trim());
                    if (ex != null) widget.onSelect(ex);
                  },
                );
              }
              final e = list[i];
              return ListTile(
                title: Text(e.label),
                subtitle: Text('${e.muscleLabel} · ${e.equipmentLabel}${e.custom ? t(' · custom') : ''}'),
                leading: used.contains(e.id)
                    ? const Icon(Icons.history, color: Colors.white38)
                    : const Icon(Icons.fitness_center, color: Colors.white12),
                trailing: widget.trailing?.call(e),
                onTap: () => widget.onSelect(e),
              );
            },
          ),
        ),
      ],
    );
  }
}

Future<Exercise?> createExerciseDialog(BuildContext context, String initialName) async {
  final name = TextEditingController(text: initialName);
  var muscle = 'Other';
  var equipment = 'Barbell';
  final created = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) => AlertDialog(
        title: Text(t('New exercise')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, autofocus: true, decoration: InputDecoration(labelText: t('Name'))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: muscle,
              decoration: InputDecoration(labelText: t('Muscle group')),
              items: [for (final m in muscleGroups) DropdownMenuItem(value: m, child: Text(t(m)))],
              onChanged: (v) => setSt(() => muscle = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: equipment,
              decoration: InputDecoration(labelText: t('Equipment')),
              items: [
                for (final m in const ['Barbell', 'Dumbbell', 'Machine', 'Cable', 'Bodyweight', 'Kettlebell', 'Other'])
                  DropdownMenuItem(value: m, child: Text(t(m)))
              ],
              onChanged: (v) => setSt(() => equipment = v!),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Create'))),
        ],
      ),
    ),
  );
  if (created != true || name.text.trim().isEmpty || !context.mounted) return null;
  return context.read<AppState>().addCustomExercise(name.text, muscle, equipment);
}
