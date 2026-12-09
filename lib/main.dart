import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/storage.dart';
import 'l10n/l10n.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/backups.dart';
import 'services/pro_store.dart';
import 'services/rest_alerts.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();

  final state = AppState(JsonStore.create());
  final alerts = RestAlerts.instance;
  state
    ..onRestScheduled = ((after, body) => alerts.schedule(after, body))
    ..onRestCancelled = (() => alerts.cancel())
    ..onWorkoutSaved = (() => _autoBackup(state));
  alerts
    ..onAction = ((a) => switch (a) {
          'minus' => state.adjustRest(-15),
          'plus' => state.adjustRest(15),
          'skip' => state.skipRest(),
          _ => null,
        })
    ..init();
  state.load().then((_) => _autoBackup(state));

  final store = ProStore(onUnlocked: state.unlockPro)..init();

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: store),
    ],
    child: const IronLogApp(),
  ));
}

/// Pro: a rolling daily backup, written at most once a day.
void _autoBackup(AppState s) {
  if (s.pro && s.loaded) Backups.instance.maybeBackup(s.exportBackup());
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (pkg, file) in [
      ('Funnel Display', 'OFL-funneldisplay.txt'),
      ('Funnel Sans', 'OFL-funnelsans.txt'),
      ('Martian Mono', 'OFL-martianmono.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([pkg], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}

class IronLogApp extends StatefulWidget {
  const IronLogApp({super.key});
  @override
  State<IronLogApp> createState() => _IronLogAppState();
}

class _IronLogAppState extends State<IronLogApp> with WidgetsBindingObserver {
  String? _accent;
  String? _lang;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The phone's language changed while IronLog was open.
  @override
  void didChangeLocales(List<Locale>? locales) {
    _lang = null;
    setState(() {});
  }

  /// Palette colours are read directly by widgets, so after an accent change
  /// every element rebuilds once to pick up the new colour.
  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) {
    final (loaded, onboarded, accent, lang) = context.select<AppState, (bool, bool, String, String)>(
        (s) => (s.loaded, s.settings.onboarded, s.settings.accent, s.settings.lang));
    if (lang != _lang) {
      final first = _lang == null;
      _lang = lang;
      if (setLanguage(lang, WidgetsBinding.instance.platformDispatcher.locale) && !first) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
      }
    }
    if (accent != _accent) {
      final first = _accent == null;
      _accent = accent;
      if (applyAccent(accent) && !first) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
      }
    }
    return MaterialApp(
      title: 'IronLog',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: appLocale,
      supportedLocales: [for (final l in languages) Locale(l.$1)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: !loaded
          ? const Scaffold(body: SizedBox.shrink())
          : onboarded
              ? const HomeShell()
              : const OnboardingScreen(),
    );
  }
}
