import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'storage.dart';

JsonStore createStore() => _FileStore();

/// Writes to a temp file and renames it, keeping one backup, so a crash
/// mid-write can never corrupt the user's history.
class _FileStore implements JsonStore {
  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}ironlog.json');
  }

  @override
  Future<String?> read() async {
    final f = await _file();
    if (await f.exists()) return f.readAsString();
    final bak = File('${f.path}.bak');
    if (await bak.exists()) return bak.readAsString();
    return null;
  }

  @override
  Future<void> write(String json) async {
    final f = await _file();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    if (await f.exists()) await f.copy('${f.path}.bak');
    await tmp.rename(f.path);
  }
}
