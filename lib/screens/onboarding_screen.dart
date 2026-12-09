import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import 'more_screen.dart';
import '../l10n/l10n.dart';

/// First run: three quick choices, then straight to the first workout.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Start { starter, blank, import }

class _OnboardingScreenState extends State<OnboardingScreen> {
  _Start _start = _Start.starter;

  Future<void> _finish() async {
    final s = context.read<AppState>();
    if (_start == _Start.blank) {
      for (final r in [...s.routines]) {
        s.deleteRoutine(r);
      }
    } else if (_start == _Start.import) {
      final added = await const MoreScreen().importCsv(context);
      if (added == 0) return; // stay here so they can pick again
      // Imported history replaces the starter split with routines built from it.
      for (final r in [...s.routines]) {
        s.deleteRoutine(r);
      }
      s.routinesFromHistory();
    }
    s.updateSettings((x) => x.onboarded = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.settings;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 28, 20, 28),
          children: [
            MonoLabel(t('IronLog'), color: Palette.mint, size: 11),
            const SizedBox(height: 10),
            Text(t('Log the lift.'), style: display(40)),
            Text(t('Skip the rest.'), style: display(40, color: Palette.lime)),
            const SizedBox(height: 12),
            Text(
              t('No account, no feed. Everything stays on this phone and works with no signal.'),
              style: TextStyle(color: Palette.mute, fontSize: 16, height: 1.45),
            ),
            const SizedBox(height: 30),
            MonoLabel(t('01 · You lift in'), size: 11),
            const SizedBox(height: 8),
            SegmentedButton<Unit>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: Unit.kg, label: Text(t('Kilograms'))),
                ButtonSegment(value: Unit.lb, label: Text(t('Pounds'))),
              ],
              selected: {st.unit},
              onSelectionChanged: (v) => s.updateSettings((x) => x.unit = v.first),
            ),
            const SizedBox(height: 26),
            MonoLabel(t('02 · Sessions a week'), size: 11),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var n = 2; n <= 6; n++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: n < 6 ? 8 : 0),
                      child: _Pick(
                        selected: st.weeklyGoal == n,
                        onTap: () => s.updateSettings((x) => x.weeklyGoal = n),
                        child: Text('$n', style: display(24, color: st.weeklyGoal == n ? Palette.bg : Palette.ink)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            MonoLabel(t('03 · Start with'), size: 11),
            const SizedBox(height: 8),
            for (final (v, title, sub) in [
              (_Start.starter, t('Push, pull, legs'), t('Three ready routines you can edit')),
              (_Start.blank, t('A blank slate'), t('Build your own routines')),
              (_Start.import, t('My Strong or Hevy history'), t('Import a CSV export, records and all')),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Pick(
                  selected: _start == v,
                  onTap: () => setState(() => _start = v),
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: _start == v ? Palette.bg : Palette.ink)),
                      const SizedBox(height: 2),
                      Text(sub,
                          style: TextStyle(fontSize: 13, color: _start == v ? Palette.limeSoft : Palette.mute)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _finish,
              child: Text(_start == _Start.import ? t('Choose the CSV file') : t("Let's lift")),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.selected, required this.onTap, required this.child, this.alignment = Alignment.center});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? Palette.lime : Palette.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: alignment,
            child: child,
          ),
        ),
      );
}
