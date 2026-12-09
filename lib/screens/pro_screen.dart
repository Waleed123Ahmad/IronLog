import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/pro_store.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';
import '../l10n/l10n.dart';

/// Pro features, in the order the upgrade screen lists them.
enum ProFeature {
  charts('Full progress history', 'Charts and records beyond the last 3 months', Icons.show_chart),
  plates('Plate calculator', 'Exactly which plates go on each side, kg or lb', Icons.circle_outlined),
  programs('Programs that progress for you', 'IronLog sets your next weights after every session',
      Icons.trending_up),
  muscles('Muscle map', 'Weekly sets per muscle group, so nothing gets skipped', Icons.grid_view_rounded),
  backups('Automatic backups', 'Daily backups, plus one tap to save to Drive or iCloud', Icons.backup_outlined),
  themes('Themes', 'Swap the lime for another accent colour', Icons.palette_outlined);

  const ProFeature(this._title, this._blurb, this.icon);
  final String _title;
  final String _blurb;
  final IconData icon;

  String get title => t(_title);
  String get blurb => t(_blurb);
}

/// Returns true if Pro is unlocked, otherwise shows the upgrade screen
/// (highlighting [feature]) and returns whether the user unlocked it there.
Future<bool> requirePro(BuildContext context, ProFeature feature) async {
  final s = context.read<AppState>();
  if (s.pro) return true;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProScreen(highlight: feature)));
  return s.pro;
}

class ProScreen extends StatelessWidget {
  const ProScreen({super.key, this.highlight});
  final ProFeature? highlight;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final store = context.watch<ProStore>();

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 32),
        children: [
          MonoLabel(t('IronLog Pro'), color: Palette.lime, size: 11),
          const SizedBox(height: 6),
          Text(t('One payment.'), style: display(34)),
          Text(t('Yours forever.'), style: display(34, color: Palette.lime)),
          const SizedBox(height: 10),
          Text(
            t('Logging, last-time numbers, the rest timer, history and CSV export stay free forever. Pro adds the tools that help you keep getting stronger.'),
            style: TextStyle(color: Palette.mute, height: 1.45),
          ),
          const SizedBox(height: 18),
          for (final f in ProFeature.values)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: f == highlight ? Palette.lime : Colors.transparent, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(f.icon, color: Palette.lime),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(f.blurb, style: const TextStyle(color: Palette.mute, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (s.pro)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Palette.limeSoft, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Palette.lime),
                  const SizedBox(width: 12),
                  Text(t('Pro is unlocked. Thank you.'), style: display(18)),
                ],
              ),
            )
          else ...[
            FilledButton(
              onPressed: store.busy ? null : store.buy,
              child: store.busy
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Palette.bg))
                  : Text(t('Unlock for {0}', [store.price])),
            ),
            const SizedBox(height: 6),
            TextButton(onPressed: store.busy ? null : store.restore, child: Text(t('Restore purchase'))),
            if (store.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(store.message!,
                    textAlign: TextAlign.center, style: const TextStyle(color: Palette.danger)),
              ),
            if (kDemoTools)
              TextButton(
                onPressed: s.unlockPro,
                child: Text(t('Unlock without paying (demo builds only)')),
              ),
          ],
          const SizedBox(height: 10),
          Text(t('No subscription. No account. Your data never leaves your phone.'),
              textAlign: TextAlign.center, style: TextStyle(color: Palette.mute, fontSize: 12)),
        ],
      ),
    );
  }
}
