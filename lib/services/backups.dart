import 'backups_stub.dart' if (dart.library.io) 'backups_io.dart' as impl;

/// Backup files are named `ironlog-YYYY-MM-DD-HHMMSS.json`.
String backupFileName(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'ironlog-${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}-'
      '${two(t.hour)}${two(t.minute)}${two(t.second)}.json';
}

/// The time in a backup file name, or null if it isn't one.
DateTime? backupTimeFromName(String name) {
  final m = RegExp(r'^ironlog-(\d{4})-(\d{2})-(\d{2})-(\d{2})(\d{2})(\d{2})\.json$').firstMatch(name);
  if (m == null) return null;
  final v = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
  return DateTime(v[0], v[1], v[2], v[3], v[4], v[5]);
}

/// One automatic backup file kept on the device.
class BackupInfo {
  const BackupInfo(this.path, this.time, this.bytes);
  final String path;
  final DateTime time;
  final int bytes;
}

/// Pro: rolling daily backups in the app's own folder, plus a share-sheet
/// export so the user can drop a copy into Google Drive, iCloud Drive or Files.
///
/// Nothing is uploaded by IronLog itself: the copy goes wherever the user
/// sends it from the share sheet.
class Backups {
  Backups._();
  static final instance = Backups._();

  static const keep = 10;
  static const every = Duration(hours: 24);

  /// False on web, where there is no app folder to keep files in.
  bool get supported => impl.supported;

  Future<List<BackupInfo>> list() => impl.list();

  /// Writes a backup if the newest one is older than [every]. Returns true if written.
  Future<bool> maybeBackup(String json, {bool force = false}) async {
    if (!supported) return false;
    try {
      final all = await list();
      if (!force && all.isNotEmpty && DateTime.now().difference(all.first.time) < every) return false;
      await impl.write(json, DateTime.now());
      final again = await list();
      for (final old in again.skip(keep)) {
        await impl.delete(old.path);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> read(BackupInfo b) => impl.read(b.path);

  /// Opens the system share sheet with a backup file.
  Future<void> share(String json) => impl.share(json, DateTime.now());
}
