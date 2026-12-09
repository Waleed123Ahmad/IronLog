import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'exercise_picker.dart';
import 'pro_screen.dart';
import '../l10n/l10n.dart';

/// Create or edit a routine. Edits are made on a copy and saved explicitly.
class RoutineEditorScreen extends StatefulWidget {
  const RoutineEditorScreen({super.key, this.routine, this.isNew = false});
  final Routine? routine;
  final bool isNew;

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  late Routine _r;
  late final TextEditingController _name;
  bool _dirty = false;

  bool get _exists => !widget.isNew && widget.routine != null;

  @override
  void initState() {
    super.initState();
    _r = widget.routine == null
        ? Routine(id: newId(), name: '', exercises: [])
        : Routine.fromJson(widget.routine!.toJson());
    _name = TextEditingController(text: _r.name);
  }

  void _edit(VoidCallback f) => setState(() {
        f();
        normalizeGroups<RoutineExercise>(_r.exercises, (e) => e.group, (e, g) => e.group = g);
        _dirty = true;
      });

  /// Joins row [i] with the next into a superset, or splits them if joined.
  void _toggleLink(int i) => _edit(() {
        final list = _r.exercises;
        final a = list[i], b = list[i + 1];
        if (a.group != null && a.group == b.group) {
          final tail = newId();
          for (var k = i + 1; k < list.length && list[k].group == a.group; k++) {
            list[k].group = tail;
          }
        } else {
          final g = a.group ?? b.group ?? newId();
          final old = b.group;
          for (final e in list) {
            if (old != null && e.group == old) e.group = g;
          }
          a.group = g;
          b.group = g;
        }
      });

  void _save() {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t('Give the routine a name first.'))));
      return;
    }
    _r.name = _name.text.trim();
    context.read<AppState>().saveRoutine(_r);
    Navigator.of(context).pop();
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty) return true;
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('Discard changes?'), style: display(22)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Keep editing'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Discard'))),
        ],
      ),
    );
    return r == true;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.unit;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_exists ? t('Edit routine') : t('New routine'), style: display(22)),
          actions: [
            if (_exists)
              IconButton(
                tooltip: t('Delete routine'),
                icon: const Icon(Icons.delete_outline, color: Palette.mute),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(t('Delete {0}?', [_r.name]), style: display(22)),
                      content: Text(t('Your workout history stays. Only the routine is removed.')),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Cancel'))),
                        FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: Palette.danger),
                            onPressed: () => Navigator.pop(c, true),
                            child: Text(t('Delete'))),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    context.read<AppState>().deleteRoutine(widget.routine!);
                    Navigator.of(context).pop();
                  }
                },
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(72, 40), shape: const StadiumBorder()),
                onPressed: _save,
                child: Text(t('Save')),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 32),
          children: [
            TextField(
              controller: _name,
              style: display(22),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: t('Push day')),
              onChanged: (_) => _dirty = true,
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(20)),
              child: SwitchListTile(
                value: _r.autoProgress,
                onChanged: (v) async {
                  if (v && !await requirePro(context, ProFeature.programs)) return;
                  _edit(() => _r.autoProgress = v);
                },
                title: Text(t('Auto-progress weights'), style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    t('Hit every set and rep and the weight goes up next time. Miss three times and it drops 10%.'),
                    style: TextStyle(color: Palette.mute, fontSize: 13)),
              ),
            ),
            const SizedBox(height: 16),
            MonoLabel(t('Exercises'), size: 11),
            const SizedBox(height: 6),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorder: (a, b) => _edit(() {
                if (b > a) b--;
                _r.exercises.insert(b, _r.exercises.removeAt(a));
              }),
              children: [
                for (var i = 0; i < _r.exercises.length; i++)
                  _ExerciseRow(
                    key: ObjectKey(_r.exercises[i]),
                    index: i,
                    re: _r.exercises[i],
                    auto: _r.autoProgress,
                    unit: u,
                    linkedNext: i + 1 < _r.exercises.length &&
                        _r.exercises[i].group != null &&
                        _r.exercises[i].group == _r.exercises[i + 1].group,
                    inSuperset: _r.exercises[i].group != null,
                    onLink: i + 1 < _r.exercises.length ? () => _toggleLink(i) : null,
                    onChanged: () => _edit(() {}),
                    onRemove: () => _edit(() => _r.exercises.removeAt(i)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final id = await pickExercise(context);
                if (id == null) return;
                final last = s.lastSession(id);
                _edit(() => _r.exercises.add(RoutineExercise(
                      exerciseId: id,
                      sets: last?.sets.length ?? 3,
                      reps: last?.sets.first.reps ?? 8,
                      restSec: s.settings.defaultRestSec,
                      increment: fromDisplay(weightStep(u), u),
                    )));
              },
              icon: const Icon(Icons.add),
              label: Text(t('Add exercise')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    super.key,
    required this.index,
    required this.re,
    required this.auto,
    required this.unit,
    required this.onChanged,
    required this.onRemove,
    this.linkedNext = false,
    this.inSuperset = false,
    this.onLink,
  });
  final bool linkedNext;
  final bool inSuperset;
  final VoidCallback? onLink;
  final int index;
  final RoutineExercise re;
  final bool auto;
  final Unit unit;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Container(
      margin: EdgeInsets.only(bottom: linkedNext ? 3 : 8),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 10),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(20),
        border: inSuperset ? Border.all(color: Palette.limeGhost, width: 1.5) : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_indicator, color: Palette.ghost, size: 20),
                ),
              ),
              Expanded(child: Text(s.exercise(re.exerciseId).label, style: display(17))),
              if (onLink != null)
                IconButton(
                  tooltip: linkedNext ? t('Split superset') : t('Superset with next'),
                  onPressed: onLink,
                  icon: Icon(linkedNext ? Icons.link : Icons.add_link,
                      size: 18, color: linkedNext ? Palette.lime : Palette.ghost),
                ),
              IconButton(
                tooltip: t('Remove'),
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 18, color: Palette.mute),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Mini(
                  label: t('Sets'),
                  value: '${re.sets}',
                  onMinus: re.sets > 1 ? () => {re.sets--, onChanged()} : null,
                  onPlus: () => {re.sets++, onChanged()},
                ),
                _Mini(
                  label: t('Reps'),
                  value: '${re.reps}',
                  onMinus: re.reps > 1 ? () => {re.reps--, onChanged()} : null,
                  onPlus: () => {re.reps++, onChanged()},
                ),
                _Mini(
                  label: t('Rest'),
                  value: fmtDuration(Duration(seconds: re.restSec)),
                  onMinus: re.restSec >= 15 ? () => {re.restSec -= 15, onChanged()} : null,
                  onPlus: () => {re.restSec += 15, onChanged()},
                ),
                if (auto) ...[
                  _Mini(
                    label: t('Start {0}', [unit.name]),
                    value: re.workingWeight == null ? t('auto') : fmtWeight(re.workingWeight!, unit, withUnit: false),
                    onMinus: () {
                      final v = toDisplay(re.workingWeight ?? 0, unit) - weightStep(unit);
                      re.workingWeight = v <= 0 ? null : fromDisplay(v, unit);
                      onChanged();
                    },
                    onPlus: () {
                      final base = re.workingWeight ?? (s.lastSession(re.exerciseId)?.topWeight ?? 0);
                      re.workingWeight = fromDisplay(toDisplay(base, unit) + weightStep(unit), unit);
                      onChanged();
                    },
                  ),
                  _Mini(
                    label: t('+ per win'),
                    value: fmtWeight(re.increment, unit, withUnit: false),
                    onMinus: re.increment > 0
                        ? () {
                            final v = toDisplay(re.increment, unit) - weightStep(unit) / 2;
                            re.increment = v <= 0 ? 0 : fromDisplay(v, unit);
                            onChanged();
                          }
                        : null,
                    onPlus: () {
                      re.increment = fromDisplay(toDisplay(re.increment, unit) + weightStep(unit) / 2, unit);
                      onChanged();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, this.onMinus, this.onPlus});
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback? f) => InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(i, size: 16, color: f == null ? Palette.line : Palette.mute),
          ),
        );
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
      decoration: BoxDecoration(color: Palette.field, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonoLabel(label, size: 9),
              Text(value, style: display(17)),
            ],
          ),
          const SizedBox(width: 4),
          btn(Icons.remove, onMinus),
          btn(Icons.add, onPlus),
        ],
      ),
    );
  }
}
