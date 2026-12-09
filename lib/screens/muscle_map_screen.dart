import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/exercise_library.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import '../l10n/l10n.dart';

/// Pro: hard sets per muscle group, as ruler ticks, so nothing gets skipped.
class MuscleMapScreen extends StatefulWidget {
  const MuscleMapScreen({super.key});
  @override
  State<MuscleMapScreen> createState() => _MuscleMapScreenState();
}

class _MuscleMapScreenState extends State<MuscleMapScreen> {
  bool _fourWeeks = false;

  static const _low = 10;
  static const _high = 20;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = DateTime.now();
    final thisWeek = AppState.weekStart(now);
    final from = _fourWeeks ? thisWeek.subtract(const Duration(days: 28)) : thisWeek;
    final to = _fourWeeks ? thisWeek : now.add(const Duration(days: 1));
    final raw = s.setsPerMuscle(from, to);
    // Four-week view shows the weekly average.
    final sets = {for (final e in raw.entries) e.key: _fourWeeks ? (e.value / 4).round() : e.value};
    final muscles = muscleGroups.where((m) => m != 'Cardio' && (m != 'Other' || sets.containsKey(m))).toList();
    final hit = muscles.where((m) => (sets[m] ?? 0) >= _low).length;

    return Scaffold(
      appBar: AppBar(title: Text(t('Muscle map'), style: display(24))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 28),
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(t('This week'))),
              ButtonSegment(value: true, label: Text(t('4-week average'))),
            ],
            selected: {_fourWeeks},
            onSelectionChanged: (v) => setState(() => _fourWeeks = v.first),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: t('{0} of {1}', [hit, muscles.length]), style: display(26)),
                TextSpan(
                    text: t(' muscle groups got {0}+ sets', [_low]),
                    style: const TextStyle(color: Palette.mute, fontSize: 15)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [for (final m in muscles) _MuscleTile(name: m, sets: sets[m] ?? 0)],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _legend(Palette.mute, t('Under {0}', [_low])),
              _legend(Palette.lime, '$_low–$_high'),
              _legend(Palette.mint, t('Over {0}', [_high])),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t('Ten to twenty hard sets per muscle a week is a common target for building muscle. Counts only finished sets.'),
            style: TextStyle(color: Palette.mute, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String t) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 14),
        child: Row(children: [
          Container(width: 4, height: 12, color: c),
          const SizedBox(width: 6),
          MonoLabel(t),
        ]),
      );
}

class _MuscleTile extends StatelessWidget {
  const _MuscleTile({required this.name, required this.sets});
  final String name;
  final int sets;

  @override
  Widget build(BuildContext context) {
    final color = sets > 20
        ? Palette.mint
        : sets >= 10
            ? Palette.lime
            : Palette.mute;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t(name), style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$sets', style: display(28, color: sets == 0 ? Palette.mute : Palette.ink)),
              const SizedBox(width: 4),
              MonoLabel(t('sets')),
            ],
          ),
          const SizedBox(height: 8),
          // 20 ticks, one per set; the 10-set mark is taller.
          SizedBox(
            height: 14,
            child: Row(
              children: [
                for (var i = 0; i < 20; i++)
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 3,
                        height: i == 9 ? 14 : 9,
                        color: i < sets ? color : Palette.line,
                      ),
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
