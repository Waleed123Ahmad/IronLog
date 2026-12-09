import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'backups.dart';
import '../l10n/l10n.dart';

const supported = true;

Future<Directory> _dir() async {
  final base = await getApplicationSupportDirectory();
  final d = Directory('${base.path}${Platform.pathSeparator}backups');
  await d.create(recursive: true);
  return d;
}

Future<List<BackupInfo>> list() async {
  final d = await _dir();
  final out = <BackupInfo>[];
  await for (final f in d.list()) {
    if (f is! File) continue;
    final name = f.uri.pathSegments.last;
    final time = backupTimeFromName(name);
    if (time == null) continue;
    out.add(BackupInfo(f.path, time, await f.length()));
  }
  out.sort((a, b) => b.time.compareTo(a.time));
  return out;
}

Future<void> write(String json, DateTime at) async {
  final d = await _dir();
  final f = File('${d.path}${Platform.pathSeparator}${backupFileName(at)}');
  final tmp = File('${f.path}.tmp');
  await tmp.writeAsString(json, flush: true);
  await tmp.rename(f.path);
}

Future<void> delete(String path) => File(path).delete();

Future<String> read(String path) => File(path).readAsString();

Future<void> share(String json, DateTime at) async {
  final tmpDir = await getTemporaryDirectory();
  final name = 'ironlog-backup-${DateFormat('yyyy-MM-dd').format(at)}.json';
  final f = File('${tmpDir.path}${Platform.pathSeparator}$name');
  await f.writeAsString(json, flush: true);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(f.path, mimeType: 'application/json', name: name)],
    subject: t('IronLog backup'),
  ));
}
