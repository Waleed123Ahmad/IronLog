import 'storage_web.dart' if (dart.library.io) 'storage_io.dart' as impl;

/// Stores the whole app database as one JSON document, on the device only.
abstract class JsonStore {
  Future<String?> read();
  Future<void> write(String json);

  static JsonStore create() => impl.createStore();
}

class MemoryStore implements JsonStore {
  String? value;
  MemoryStore([this.value]);
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String json) async => value = json;
}
