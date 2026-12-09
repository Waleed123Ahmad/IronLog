// IronLog's translations. English text is the key: `t('Finish workout?')`
// looks it up in the Arabic or Turkish table and falls back to English.
// Values go in with `{0}`, `{1}`: `t('{0} sets', [n])`.
//
// test/l10n_test.dart checks that every t('...') in lib/ has an Arabic and
// a Turkish entry, so a new string can't ship untranslated.

import 'package:flutter/widgets.dart' show Locale;
import 'package:intl/intl.dart';

import 'ar.dart';
import 'exercises_ar.dart';
import 'exercises_tr.dart';
import 'tr.dart';

/// Languages the app speaks, as (code, name in that language).
const languages = [('en', 'English'), ('ar', 'العربية'), ('tr', 'Türkçe')];

const _tables = <String, Map<String, String>>{'ar': ar, 'tr': tr};
const _exerciseTables = <String, Map<String, String>>{'ar': exercisesAr, 'tr': exercisesTr};

String _lang = 'en';

/// The language in use: 'en', 'ar' or 'tr'.
String get appLang => _lang;
bool get isRtl => _lang == 'ar';
Locale get appLocale => Locale(_lang);

/// Picks the language: [choice] is a code from [languages], or '' to follow
/// the phone. Returns true if it changed.
bool setLanguage(String choice, Locale device) {
  var code = choice.isNotEmpty ? choice : device.languageCode;
  if (!languages.any((l) => l.$1 == code)) code = 'en';
  if (code == _lang) return false;
  _lang = code;
  Intl.defaultLocale = code;
  // Keep Western digits in dates, to match the numbers everywhere else.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  return true;
}

/// Translates [en] into the current language, filling `{0}`, `{1}`… from [args].
String t(String en, [List<Object?> args = const []]) {
  var s = _tables[_lang]?[en] ?? en;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}

/// Picks between singular and plural English keys, then translates.
/// Arabic and Turkish tables give each key the right form for those numbers.
String tn(int n, String one, String many) => t(n == 1 ? one : many, [n]);

/// A built-in exercise name like "Bench Press (Barbell)" in the current
/// language. Names the user typed are left alone.
String exerciseName(String en) {
  final table = _exerciseTables[_lang];
  if (table == null) return en;
  final whole = table[en];
  if (whole != null) return whole;
  final m = RegExp(r'^(.*) \((.*)\)$').firstMatch(en);
  if (m == null) return en;
  final base = table[m.group(1)!];
  if (base == null) return en;
  return '$base (${t(m.group(2)!)})';
}

/// Upper case that knows Turkish dotted and dotless i.
String upper(String s) =>
    _lang == 'tr' ? s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase() : s.toUpperCase();
