import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../files.dart';
import '../logic/importers.dart';
import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import '../services/backups.dart';
import '../services/rest_alerts.dart';
import 'backups_screen.dart';
import 'muscle_map_screen.dart';
import 'plate_calculator_screen.dart';
import 'programs_screen.dart';
import 'pro_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _toast(BuildContext context, String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  /// Picks a Strong, Hevy or IronLog CSV and merges it in. Returns workouts added.
  Future<int> importCsv(BuildContext context) async {
    final s = context.read<AppState>();
    final text = await pickTextFile(['csv']);
    if (text == null || !context.mounted) return 0;
    try {
      final result = importWorkoutCsv(text, resolveExercise: s.resolveExerciseName, assumedUnit: s.unit);
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Import from ${result.source}?', style: display(22)),
          content: Text('${result.workouts.length} workouts and ${result.setCount} sets, from '
              '${DateFormat.yMMMd().format(result.workouts.first.start)} to '
              '${DateFormat.yMMMd().format(result.workouts.last.start)}. '
              'Workouts you already have are skipped.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Import')),
          ],
        ),
      );
      if (ok != true || !context.mounted) return 0;
      final added = s.mergeImported(result);
      _toast(context, 'Imported $added workouts from ${result.source}.');
      return added;
    } on ImportException catch (e) {
      _toast(context, e.message);
    } catch (e) {
      _toast(context, "Couldn't read that file. Export it again from the other app and retry.");
    }
    return 0;
  }

  Future<void> _export(BuildContext context, {required bool backup}) async {
    final s = context.read<AppState>();
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final saved = backup
          ? await saveTextFile('ironlog-backup-$stamp.json', s.exportBackup(), 'application/json')
          : await saveTextFile('ironlog-workouts-$stamp.csv', s.exportCsv(), 'text/csv');
      if (saved && context.mounted) _toast(context, backup ? 'Backup saved.' : 'Workouts exported.');
    } catch (e) {
      if (context.mounted) _toast(context, "Couldn't save the file: $e");
    }
  }

  Future<void> _restore(BuildContext context) async {
    final s = context.read<AppState>();
    final text = await pickTextFile(['json']);
    if (text == null || !context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Restore this backup?', style: display(22)),
        content: const Text('Everything currently in IronLog is replaced by the backup. '
            'Export a backup first if you want to keep it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Palette.danger),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Replace my data')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      s.restoreBackup(text);
      _toast(context, 'Backup restored.');
    } catch (e) {
      _toast(context, "That file isn't an IronLog backup.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.settings;
    Widget go(IconData icon, String title, String sub, VoidCallback onTap) => ListTile(
          leading: Icon(icon, color: Palette.lime),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub, style: const TextStyle(color: Palette.mute, fontSize: 13)),
          trailing: const Icon(Icons.chevron_right, color: Palette.ghost),
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppBar(title: Text('More', style: display(26))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _ProCard(pro: s.pro),
          const _Group('Tools'),
          _Box(children: [
            go(Icons.circle_outlined, 'Plate calculator', 'Which plates go on each side', () async {
              if (!await requirePro(context, ProFeature.plates) || !context.mounted) return;
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlateCalculatorScreen()));
            }),
            go(Icons.trending_up, 'Programs', 'Plans that set your next weights',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProgramsScreen()))),
            go(Icons.grid_view_rounded, 'Muscle map', 'Sets per muscle group this week', () async {
              if (!await requirePro(context, ProFeature.muscles) || !context.mounted) return;
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MuscleMapScreen()));
            }),
          ]),
          const _Group('Settings'),
          _Box(children: [
            ListTile(
              title: const Text('Units', style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: SegmentedButton<Unit>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: Unit.kg, label: Text('kg')),
                  ButtonSegment(value: Unit.lb, label: Text('lb')),
                ],
                selected: {st.unit},
                onSelectionChanged: (v) => s.updateSettings((x) => x.unit = v.first),
              ),
            ),
            _StepTile(
              title: 'Weekly goal',
              value: '${st.weeklyGoal} sessions',
              onMinus: st.weeklyGoal > 1 ? () => s.updateSettings((x) => x.weeklyGoal--) : null,
              onPlus: st.weeklyGoal < 14 ? () => s.updateSettings((x) => x.weeklyGoal++) : null,
            ),
            _StepTile(
              title: 'Default rest',
              value: fmtDuration(Duration(seconds: st.defaultRestSec)),
              onMinus: st.defaultRestSec > 15 ? () => s.updateSettings((x) => x.defaultRestSec -= 15) : null,
              onPlus: st.defaultRestSec < 600 ? () => s.updateSettings((x) => x.defaultRestSec += 15) : null,
            ),
            SwitchListTile(
              value: st.keepAwake,
              onChanged: (v) => s.updateSettings((x) => x.keepAwake = v),
              title: const Text('Keep screen on during workouts', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (RestAlerts.instance.supported && defaultTargetPlatform == TargetPlatform.android)
              const _ExactAlarmTile(),
            ListTile(
              title: const Text('Accent colour', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: s.pro ? null : const Text('Pro', style: TextStyle(color: Palette.mute, fontSize: 13)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final a in accents)
                    GestureDetector(
                      onTap: () async {
                        if (a.id != 'lime' && !await requirePro(context, ProFeature.themes)) return;
                        s.updateSettings((x) => x.accent = a.id);
                      },
                      child: Semantics(
                        button: true,
                        selected: st.accent == a.id,
                        label: '${a.name} accent',
                        child: Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            color: a.main,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: st.accent == a.id ? Palette.ink : Colors.transparent, width: 2.5),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ]),
          const _Group('Your data'),
          _Box(children: [
            go(Icons.download_outlined, 'Import from Strong or Hevy', 'Bring your history over from a CSV export',
                () => importCsv(context)),
            go(Icons.table_view_outlined, 'Export workouts (CSV)', 'Every set, readable in any spreadsheet',
                () => _export(context, backup: false)),
            go(Icons.save_outlined, 'Back up everything', 'Workouts, routines and settings in one file',
                () => _export(context, backup: true)),
            go(Icons.restore, 'Restore a backup', 'Replace what is here with a backup file',
                () => _restore(context)),
            if (Backups.instance.supported)
              go(Icons.backup_outlined, 'Automatic backups', s.pro ? 'Daily, plus Drive or iCloud' : 'Pro', () async {
                if (!await requirePro(context, ProFeature.backups) || !context.mounted) return;
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackupsScreen()));
              }),
            if (kDebugMode)
              go(Icons.science_outlined, 'Load demo history', 'Debug builds only: 3 months of sample training',
                  () {
                s.loadDemoData();
                _toast(context, 'Demo history added.');
              }),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('IronLog', style: display(20)),
                const SizedBox(height: 4),
                MonoLabel('${s.history.length} workouts · stored on this device only'),
                const SizedBox(height: 4),
                const Text('No account. Works with no signal.', style: TextStyle(color: Palette.mute)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard({required this.pro});
  final bool pro;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Material(
          color: pro ? Palette.card : Palette.limeSoft,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProScreen())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoLabel(pro ? 'Pro · unlocked' : 'IronLog Pro', color: Palette.lime),
                        const SizedBox(height: 4),
                        Text(pro ? 'Thanks for backing IronLog.' : 'Charts, plates, programs. One payment.',
                            style: display(18)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Palette.lime),
                ],
              ),
            ),
          ),
        ),
      );
}

class _ExactAlarmTile extends StatefulWidget {
  const _ExactAlarmTile();
  @override
  State<_ExactAlarmTile> createState() => _ExactAlarmTileState();
}

class _ExactAlarmTileState extends State<_ExactAlarmTile> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from the system "Alarms & reminders" page.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) RestAlerts.instance.refreshExact();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: RestAlerts.instance.exact,
        builder: (context, ok, _) => ListTile(
          title: const Text('Rest alert on time', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(ok ? 'Allowed: the alert fires to the second' : 'Off: Android may delay it by a minute',
              style: const TextStyle(color: Palette.mute, fontSize: 13)),
          trailing: ok
              ? Icon(Icons.check, color: Palette.lime)
              : TextButton(onPressed: RestAlerts.instance.requestExactAlarms, child: const Text('Allow')),
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: MonoLabel(text, size: 11));
}

class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Material(type: MaterialType.transparency, child: Column(children: children)),
      );
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.title, required this.value, this.onMinus, this.onPlus});
  final String title;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(onPressed: onMinus, icon: const Icon(Icons.remove, size: 18)),
            Text(value, style: display(16)),
            IconButton(onPressed: onPlus, icon: const Icon(Icons.add, size: 18)),
          ],
        ),
      );
}
