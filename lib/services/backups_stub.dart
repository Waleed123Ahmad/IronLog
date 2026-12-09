import 'backups.dart';

const supported = false;
Future<List<BackupInfo>> list() async => const [];
Future<void> write(String json, DateTime at) async {}
Future<void> delete(String path) async {}
Future<String> read(String path) async => throw UnsupportedError('No backups on this platform');
Future<void> share(String json, DateTime at) async => throw UnsupportedError('No share sheet on this platform');
