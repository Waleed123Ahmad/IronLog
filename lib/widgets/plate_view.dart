import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/plates.dart';
import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../l10n/l10n.dart';

/// Draws a barbell loaded for [target] (in the display unit) and lists the
/// plates per side.
class PlateView extends StatelessWidget {
  const PlateView({super.key, required this.target});
  final double target;

  static final _colors = <double, Color>{
    25: Color(0xFFE53935), 20: Color(0xFF1E88E5), 15: Color(0xFFFDD835),
    10: Color(0xFF43A047), 5: Color(0xFFECEFF1), 2.5: Color(0xFFE53935),
    1.25: Color(0xFFB0BEC5), 45: Color(0xFF1E88E5), 35: Color(0xFFFDD835),
  };

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>().settings;
    final u = st.unit;
    final bar = u == Unit.kg ? st.barKg : st.barLb;
    final plates = u == Unit.kg ? st.platesKg : st.platesLb;
    final r = calcPlates(target, bar, plates);
    final maxP = plates.isEmpty ? 1.0 : plates.reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 110,
          child: Row(
            children: [
              Container(width: 40, height: 12, color: Colors.grey.shade600),
              Container(width: 8, height: 34, color: Colors.grey.shade500),
              for (final p in r.perSide)
                Container(
                  width: 14,
                  height: 40 + 64 * (p / maxP),
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: _colors[p] ?? Colors.blueGrey,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              Expanded(child: Container(height: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          r.perSide.isEmpty
              ? (target < bar ? t('Less than the bar ({0} {1})', [fmtNum(bar), u.name]) : t('Empty bar'))
              : t('Per side: {0}', [r.perSide.map(fmtNum).join(' + ')]),
          style: display(20),
        ),
        Text(
          'Bar ${fmtNum(bar)} ${u.name}${r.exact || target < bar ? '' : ' · closest is ${fmtNum(r.achieved)} ${u.name}'}',
          style: TextStyle(color: r.exact || target < bar ? Colors.white60 : Colors.orangeAccent),
        ),
      ],
    );
  }
}
