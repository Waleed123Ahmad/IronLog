import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/units.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/plate_view.dart';
import '../widgets/signature.dart';
import '../l10n/l10n.dart';

class PlateCalculatorScreen extends StatefulWidget {
  const PlateCalculatorScreen({super.key});
  @override
  State<PlateCalculatorScreen> createState() => _PlateCalculatorScreenState();
}

class _PlateCalculatorScreenState extends State<PlateCalculatorScreen> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: context.read<AppState>().unit == Unit.kg ? '100' : '225');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.settings;
    final u = st.unit;
    final v = double.tryParse(_c.text.replaceAll(',', '.')) ?? 0;
    final all = u == Unit.kg
        ? const <double>[50, 25, 20, 15, 10, 5, 2.5, 2, 1.25, 1, 0.5]
        : const <double>[55, 45, 35, 25, 15, 10, 5, 2.5, 1.25];
    final available = u == Unit.kg ? st.platesKg : st.platesLb;

    return Scaffold(
      appBar: AppBar(title: Text(t('Plate calculator'), style: display(24))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: display(34),
            decoration: InputDecoration(labelText: t('Target weight'), suffixText: u.name),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final double d in [-weightStep(u), weightStep(u)])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: OutlinedButton(
                    onPressed: () => setState(() => _c.text = fmtNum((v + d).clamp(0.0, 9999.0))),
                    child: Text(d > 0 ? '+${fmtNum(d)}' : fmtNum(d)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          PlateView(target: v),
          const SizedBox(height: 32),
          MonoLabel(t('Bar weight'), size: 11),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final b in u == Unit.kg ? const <double>[20, 15, 10, 25] : const <double>[45, 35, 15, 55])
                ChoiceChip(
                  label: Text('${fmtNum(b)} ${u.name}'),
                  selected: (u == Unit.kg ? st.barKg : st.barLb) == b,
                  onSelected: (_) => s.updateSettings((x) => u == Unit.kg ? x.barKg = b : x.barLb = b),
                ),
            ],
          ),
          const SizedBox(height: 20),
          MonoLabel(t('Plates in your gym'), size: 11),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in all)
                FilterChip(
                  label: Text(fmtNum(p)),
                  selectedColor: accent.withValues(alpha: 0.3),
                  selected: available.contains(p),
                  onSelected: (on) => s.updateSettings((x) {
                    final list = u == Unit.kg ? x.platesKg : x.platesLb;
                    on ? list.add(p) : list.remove(p);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
