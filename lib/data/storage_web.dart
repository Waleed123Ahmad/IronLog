import 'package:shared_preferences/shared_preferences.dart';

import 'storage.dart';

JsonStore createStore() => _PrefsStore();

class _PrefsStore implements JsonStore {
  static const _key = 'ironlog_db';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String json) async =>
      (await SharedPreferences.getInstance()).setString(_key, json);
}
