import 'package:flutter/material.dart';

const navy = Color(0xff0b0d1b);
const surface = Color(0xff13172a);
const surfaceRaised = Color(0xff191e35);
const border = Color(0xff2a304b);
const ink = Color(0xfff3f1ff);
const muted = Color(0xffa5aec8);
const lavender = Color(0xffc7adff);
const violet = Color(0xffb79aff);
const accentSurface = Color(0xff282044);
const mint = Color(0xff74e2c4);
const gold = Color(0xffffcf83);

ThemeData quizoraTheme() {
  final colors =
      ColorScheme.fromSeed(
        seedColor: violet,
        brightness: Brightness.dark,
      ).copyWith(
        primary: lavender,
        onPrimary: const Color(0xff211037),
        primaryContainer: accentSurface,
        onPrimaryContainer: ink,
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: muted,
        secondary: mint,
        outline: border,
        outlineVariant: border,
      );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final fields = OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: const BorderSide(color: border),
  );
  return base.copyWith(
    scaffoldBackgroundColor: navy,
    appBarTheme: const AppBarTheme(
      backgroundColor: navy,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 40,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.6,
            color: ink,
          ),
          headlineMedium: const TextStyle(
            fontSize: 32,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            color: ink,
          ),
          titleLarge: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
            color: ink,
          ),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.45, color: muted),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.45, color: muted),
        )
        .apply(fontFamily: 'Roboto'),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: const BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: navy,
      border: fields,
      enabledBorder: fields,
      focusedBorder: fields.copyWith(
        borderSide: const BorderSide(color: lavender, width: 1.5),
      ),
      labelStyle: const TextStyle(color: muted),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Color(0xff101223),
      indicatorColor: accentSurface,
      selectedIconTheme: IconThemeData(color: lavender),
      selectedLabelTextStyle: TextStyle(
        color: lavender,
        fontWeight: FontWeight.w700,
      ),
      unselectedIconTheme: IconThemeData(color: muted),
      unselectedLabelTextStyle: TextStyle(color: muted),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xff101223),
      indicatorColor: accentSurface,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: surfaceRaised,
      side: const BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: surfaceRaised,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
    ),
  );
}
