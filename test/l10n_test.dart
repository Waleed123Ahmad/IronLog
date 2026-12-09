import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/data/exercise_library.dart';
import 'package:ironlog/l10n/ar.dart';
import 'package:ironlog/l10n/exercises_ar.dart';
import 'package:ironlog/l10n/exercises_tr.dart';
import 'package:ironlog/l10n/l10n.dart';
import 'package:ironlog/l10n/tr.dart';
import 'package:ironlog/models.dart';

/// Every literal passed to t() or tn() in lib/, unescaped.
Set<String> sourceKeys() {
  const lit = r"""('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")""";
  final one = RegExp(r'(?<![\w.])t\(\s*' + lit);
  final two = RegExp(r'(?<![\w.])tn\([^,]+,\s*' + lit + r'\s*,\s*' + lit);
  String unq(String s) => s
      .substring(1, s.length - 1)
      .replaceAll(r"\'", "'")
      .replaceAll(r'\"', '"')
      .replaceAll(r'\n', '\n')
      .replaceAll(r'\$', r'$');
  final keys = <String>{};
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart') || f.path.contains('l10n')) continue;
    final src = f.readAsStringSync();
    for (final m in one.allMatches(src)) {
      keys.add(unq(m.group(1)!));
    }
    for (final m in two.allMatches(src)) {
      keys..add(unq(m.group(1)!))..add(unq(m.group(2)!));
    }
  }
  return keys;
}

void main() {
  tearDown(() => setLanguage('en', const Locale('en')));

  test('every UI string has Arabic and Turkish text', () {
    final keys = sourceKeys();
    expect(keys.length, greaterThan(250));
    expect(keys.where((k) => !ar.containsKey(k)), isEmpty, reason: 'missing in ar.dart');
    expect(keys.where((k) => !tr.containsKey(k)), isEmpty, reason: 'missing in tr.dart');
  });

  test('translations keep their placeholders', () {
    final ph = RegExp(r'\{\d\}');
    for (final table in [ar, tr]) {
      for (final e in table.entries) {
        final want = ph.allMatches(e.key).map((m) => m[0]).toSet();
        final got = ph.allMatches(e.value).map((m) => m[0]).toSet();
        expect(got, want, reason: e.key);
      }
    }
  });

  test('muscle groups, equipment, set types and every built-in exercise translate', () {
    for (final m in muscleGroups) {
      expect(ar.containsKey(m) && tr.containsKey(m), isTrue, reason: m);
    }
    for (final t in SetType.values) {
      expect(ar.containsKey(t.label), isTrue, reason: t.label);
    }
    for (final lang in ['ar', 'tr']) {
      setLanguage(lang, const Locale('en'));
      for (final e in bundledExercises) {
        expect(e.label, isNot(e.name), reason: '$lang: ${e.name}');
        expect(ar.containsKey(e.equipment) && tr.containsKey(e.equipment), isTrue, reason: e.equipment);
      }
    }
    expect(exercisesAr.length, exercisesTr.length);
  });

  test('t fills placeholders and follows the chosen language', () {
    expect(t('{0} of {1}', [3, 4]), '3 of 4');
    setLanguage('tr', const Locale('en'));
    expect(t('Finish'), 'Bitir');
    expect(tn(2, '{0} set', '{0} sets'), '2 set');
    expect(upper('bitir'), 'BİTİR');
    setLanguage('ar', const Locale('en'));
    expect(isRtl, isTrue);
    expect(t('Finish'), 'إنهاء');
    expect(exerciseName('Bench Press (Barbell)'), 'ضغط البنش (بار)');
    expect(exerciseName('My Own Thing'), 'My Own Thing');
  });

  test('empty choice follows the phone, unknown phone languages fall back to English', () {
    setLanguage('', const Locale('tr'));
    expect(appLang, 'tr');
    setLanguage('', const Locale('fr'));
    expect(appLang, 'en');
  });
}
