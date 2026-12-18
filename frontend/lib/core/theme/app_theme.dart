import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

const String appFontFamily = 'Poppins';

ThemeData quizoraTheme() {
  const colorScheme = ColorScheme.light(
    primary: AppColors.teal,
    onPrimary: Colors.white,
    primaryContainer: AppColors.tealSoft,
    onPrimaryContainer: AppColors.tealDark,
    secondary: AppColors.navy,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.surfaceSubtle,
    onSecondaryContainer: AppColors.navy,
    surface: AppColors.surface,
    onSurface: AppColors.navy,
    onSurfaceVariant: AppColors.slate,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.canvas,
    surfaceContainer: AppColors.surfaceSubtle,
    surfaceContainerHigh: Color(0xFFE8EEF6),
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
    error: AppColors.danger,
    onError: Colors.white,
    errorContainer: AppColors.dangerSoft,
    onErrorContainer: AppColors.danger,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    brightness: Brightness.light,
    fontFamily: appFontFamily,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: const BorderSide(color: AppColors.borderStrong),
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.canvas,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.navy,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.navy,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    ),
    textTheme: base.textTheme
        .apply(
          fontFamily: appFontFamily,
          bodyColor: AppColors.navy,
          displayColor: AppColors.navy,
        )
        .copyWith(
          headlineLarge: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: AppColors.navy,
          ),
          headlineMedium: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 22,
            height: 1.24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
            color: AppColors.navy,
          ),
          headlineSmall: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 19,
            height: 1.28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.navy,
          ),
          titleLarge: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 17,
            height: 1.32,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.15,
            color: AppColors.navy,
          ),
          titleMedium: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 14.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
          ),
          bodyLarge: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 14.5,
            height: 1.5,
            color: AppColors.slate,
          ),
          bodyMedium: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 13.5,
            height: 1.5,
            color: AppColors.slate,
          ),
          bodySmall: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 12,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: AppColors.slate,
          ),
          labelLarge: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.teal, width: 1.8),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.danger, width: 1.8),
      ),
      labelStyle: const TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.slate,
      ),
      hintStyle: const TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.slateMuted,
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.tealSoft,
      selectedIconTheme: IconThemeData(color: AppColors.tealDark, size: 20),
      selectedLabelTextStyle: TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.tealDark,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      unselectedIconTheme: IconThemeData(color: AppColors.slate, size: 20),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.slate,
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.tealSoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.tealDark : AppColors.slate,
          size: 20,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: appFontFamily,
          color: selected ? AppColors.tealDark : AppColors.slate,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 11.5,
        );
      }),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.tealSoft,
      side: const BorderSide(color: AppColors.borderStrong),
      labelStyle: const TextStyle(
        fontFamily: appFontFamily,
        color: AppColors.navy,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: appFontFamily,
        color: Colors.white,
        fontSize: 13.5,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.slateMuted,
        elevation: 0,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.borderStrong),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.tealDark,
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.slate,
      textColor: AppColors.navy,
      subtitleTextStyle: TextStyle(
        fontFamily: appFontFamily,
        fontSize: 12.5,
        color: AppColors.slate,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
      linearTrackColor: AppColors.border,
      circularTrackColor: AppColors.border,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.teal;
        return null;
      }),
      side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
  );
}
