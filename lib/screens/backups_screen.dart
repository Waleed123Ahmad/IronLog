import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/backups.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature.dart';

/// Pro: the daily backups IronLog keeps on the device, and a way to send one
/// to Google Drive, iCloud Drive or anywhere else through the share sheet.
class BackupsScreen extends StatefulWidget {
  const BackupsScreen({super.key});
  @override
  State<BackupsScreen> createState() => _BackupsScreenState();
}

class _BackupsScreenState extends State<BackupsScreen> {
  late Future<List<BackupInfo>> _list = Backups.instance.list();

  void _reload() {
    if (!mounted) return;
    setState(() {
      _list = Backups.instance.list();
    });
  }
  void _toast(String m) {
    if (mounted) _show(m);
  }

  void _show(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _restore(BackupInfo b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Restore this backup?', style: display(22)),
        content: Text('Everything in IronLog is replaced with the backup from '
            '${DateFormat.yMMMd().add_jm().format(b.time)}. What is here now is backed up first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Palette.danger),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Replace my data')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final s = context.read<AppState>();
    try {
      final text = await Backups.instance.read(b);
      await Backups.instance.maybeBackup(s.exportBackup(), force: true);
      s.restoreBackup(text);
      _toast('Backup restored.');
      _reload();
    } catch (_) {
      _toast("That backup couldn't be read.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text('Backups', style: display(24))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(6, 0, 6, 14),
            child: Text(
              'IronLog keeps a backup of everything once a day, and the last ${Backups.keep}. '
              'They live on this phone, so also save one to Google Drive or iCloud now and then: '
              'that copy survives losing the phone.',
              style: TextStyle(color: Palette.mute, height: 1.45),
            ),
          ),
          FilledButton.icon(
            onPressed: () async {
              try {
                await Backups.instance.share(s.exportBackup());
              } catch (e) {
                _toast("Couldn't open the share sheet.");
              }
            },
            icon: const Icon(Icons.ios_share),
            label: const Text('Save a copy to Drive or iCloud'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              await Backups.instance.maybeBackup(s.exportBackup(), force: true);
              _reload();
              _toast('Backed up.');
            },
            child: const Text('Back up now'),
          ),
          const SizedBox(height: 20),
          const MonoLabel('On this phone', size: 11),
          const SizedBox(height: 8),
          FutureBuilder<List<BackupInfo>>(
            future: _list,
            builder: (context, snap) {
              final items = snap.data ?? const [];
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              }
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('No backups yet. Tap Back up now, or IronLog makes one the next time you open it.', style: TextStyle(color: Palette.mute)),
                );
              }
              return Container(
                decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(24)),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                      for (final b in items)
                        ListTile(
                          title: Text(DateFormat.yMMMEd().format(b.time),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: MonoLabel('${DateFormat.jm().format(b.time)} · ${(b.bytes / 1024).ceil()} KB'),
                          trailing: TextButton(onPressed: () => _restore(b), child: const Text('Restore')),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
