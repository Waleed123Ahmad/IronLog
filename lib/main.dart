import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/storage.dart';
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

class _IronLogAppState extends State<IronLogApp> {
  String? _accent;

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
    final (loaded, onboarded, accent) =
        context.select<AppState, (bool, bool, String)>((s) => (s.loaded, s.settings.onboarded, s.settings.accent));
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
      home: !loaded
          ? const Scaffold(body: SizedBox.shrink())
          : onboarded
              ? const HomeShell()
              : const OnboardingScreen(),
    );
  }
}
