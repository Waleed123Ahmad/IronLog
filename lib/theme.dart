import 'package:flutter/material.dart';
import 'l10n/l10n.dart';

/// IronLog "graphite and lime" design system.
///
/// Signature details (keep them consistent across screens):
/// - Ghost digits: last time's numbers drawn as outlined digits behind today's.
/// - Plate rings: progress drawn as a barbell plate (rim, ring, centre hole).
/// - Ruler ticks: charts are vertical tick marks on a measured baseline.
/// - Edge timer: rest time drains as a lime bar along the left screen edge.
/// - Mono labels: counters and small labels in Martian Mono, upper case.
class Palette {
  static const bg = Color(0xFF0F1113);
  static const card = Color(0xFF1A1D21);
  static const field = Color(0xFF24282D);
  static const line = Color(0xFF2F343A);
  static const ghost = Color(0xFF3A4046);
  static const ink = Color(0xFFEEF0EC);
  static const mute = Color(0xFF8A9096);
  // The accent trio is mutable so Pro themes can swap it (see [applyAccent]).
  static Color lime = accents.first.main;
  static Color limeSoft = accents.first.soft;
  static Color limeGhost = accents.first.ghost;
  static const mint = Color(0xFF7FD8C4);
  static const danger = Color(0xFFFF6B5E);
}

/// An accent colour set: main colour, a dark tint for fills, a dim one for ghosts.
class Accent {
  const Accent(this.id, this.name, this.main, this.soft, this.ghost);
  final String id;
  final String name;
  String get label => t(name);
  final Color main;
  final Color soft;
  final Color ghost;
}

const accents = [
  Accent('lime', 'Lime', Color(0xFFC8F169), Color(0xFF2E3A1F), Color(0xFF4C5E33)),
  Accent('mint', 'Mint', Color(0xFF7FE0C2), Color(0xFF1C3530), Color(0xFF345A50)),
  Accent('signal', 'Signal', Color(0xFFFF8A4C), Color(0xFF3C2418), Color(0xFF66402C)),
  Accent('ice', 'Ice', Color(0xFF9CCBFF), Color(0xFF1D2B3B), Color(0xFF384E66)),
  Accent('coral', 'Coral', Color(0xFFFF8FA3), Color(0xFF3B2026), Color(0xFF663A44)),
  Accent('chalk', 'Chalk', Color(0xFFE9E6DC), Color(0xFF2D2C29), Color(0xFF55534C)),
];

/// Sets the accent colours. Returns true if they changed.
bool applyAccent(String id) {
  final a = accents.firstWhere((a) => a.id == id, orElse: () => accents.first);
  if (Palette.lime == a.main) return false;
  Palette.lime = a.main;
  Palette.limeSoft = a.soft;
  Palette.limeGhost = a.ghost;
  return true;
}

// Short aliases used throughout the screens.
Color get accent => Palette.lime;
Color get success => Palette.lime;
const Color recordGold = Palette.mint;
const Color surface = Palette.card;
const Color surfaceHigh = Palette.field;

/// Martian Mono carries the arrows (→ ↑) the Funnel fonts lack, so they
/// render offline instead of waiting on a system or web fallback font.
const symbolFallback = ['MartianMono'];

/// Headings and big numbers.
TextStyle display(double size, {Color? color, FontWeight weight = FontWeight.w800}) =>
    TextStyle(
      fontFamily: 'FunnelDisplay',
      fontFamilyFallback: symbolFallback,
      fontSize: size,
      fontWeight: weight,
      color: color ?? Palette.ink,
      letterSpacing: size >= 26 ? -0.8 : -0.2,
      height: 1.1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Small upper-case labels and counters ("01/03", "REST").
TextStyle mono(double size, {Color? color, FontWeight weight = FontWeight.w600}) =>
    TextStyle(
      fontFamily: 'MartianMono',
      fontSize: size,
      fontWeight: weight,
      color: color ?? Palette.mute,
      letterSpacing: 0.4,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Outlined "ghost" version of [display].
TextStyle ghostStyle(double size, Color stroke) => TextStyle(
      fontFamily: 'FunnelDisplay',
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = stroke,
    );

ThemeData buildTheme() {
  const body = 'FunnelSans';
  final scheme = ColorScheme.fromSeed(seedColor: Palette.lime, brightness: Brightness.dark).copyWith(
    primary: Palette.lime,
    onPrimary: Palette.bg,
    secondary: Palette.mint,
    onSecondary: Palette.bg,
    surface: Palette.bg,
    onSurface: Palette.ink,
    onSurfaceVariant: Palette.mute,
    surfaceContainerLowest: Palette.bg,
    surfaceContainerLow: Palette.card,
    surfaceContainer: Palette.card,
    surfaceContainerHigh: Palette.card,
    surfaceContainerHighest: Palette.field,
    outline: Palette.ghost,
    outlineVariant: Palette.line,
    error: Palette.danger,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: body, fontFamilyFallback: symbolFallback);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.bg,
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: Palette.bg,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: display(24),
    ),
    cardTheme: const CardThemeData(
      color: Palette.card,
      elevation: 0,
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Palette.limeSoft,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Palette.lime : Palette.mute)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontFamily: body, fontFamilyFallback: symbolFallback,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? Palette.lime : Palette.mute)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.lime,
        foregroundColor: Palette.bg,
        minimumSize: const Size(48, 54),
        textStyle: TextStyle(fontFamily: body, fontFamilyFallback: symbolFallback, fontSize: 17, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line, width: 1.5),
        minimumSize: const Size(48, 52),
        textStyle: TextStyle(fontFamily: body, fontFamilyFallback: symbolFallback, fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Palette.lime,
        textStyle: TextStyle(fontFamily: body, fontFamilyFallback: symbolFallback, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Palette.card,
      selectedColor: Palette.limeSoft,
      side: const BorderSide(color: Palette.line),
      labelStyle: TextStyle(fontFamily: body, fontFamilyFallback: symbolFallback, color: Palette.ink, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: Palette.card,
        selectedBackgroundColor: Palette.lime,
        selectedForegroundColor: Palette.bg,
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.field,
      border: OutlineInputBorder(
          borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(14))),
      focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Palette.lime, width: 1.5),
          borderRadius: BorderRadius.all(Radius.circular(14))),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Palette.card),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.card,
      showDragHandle: true,
    ),
    popupMenuTheme: const PopupMenuThemeData(color: Palette.field),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.field,
      contentTextStyle: TextStyle(fontFamily: body, fontFamilyFallback: symbolFallback, color: Palette.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Palette.bg : Palette.mute),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Palette.lime : Palette.field),
    ),
  );
}
