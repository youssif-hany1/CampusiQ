import 'package:flutter/material.dart';

/// CampusIQ design tokens, sampled from the mobile design PDF:
/// deep navy header, emerald accent, pale blue-grey background,
/// white rounded cards.
class AppColors {
  AppColors._();

  static const navy = Color(0xFF0E2A3F); // header / login hero
  static const navySoft = Color(0xFF1B3A52); // building selector bar
  static const emerald = Color(0xFF0A8A5F); // primary accent / buttons
  static const emeraldDark = Color(0xFF06714E);
  static const mint = Color(0xFFE3F4EC); // soft green fills
  static const background = Color(0xFFF2F5F7);
  static const card = Colors.white;
  static const ink = Color(0xFF16324A); // headings
  static const muted = Color(0xFF6B7F8F); // secondary text
  static const border = Color(0xFFE1E9EE);
  static const amber = Color(0xFFF5A623);
  static const amberSoft = Color(0xFFFFF3E0);
  static const red = Color(0xFFD64545);
  // Emerald side drawer, matched to the web sidebar.
  static const sidebarDeep = Color(0xFF0E3527);
  static const sidebar = Color(0xFF14532D);
  static const sidebarSoft = Color(0xFF1B6B45); // selected / chips
  static const sidebarText = Color(0xFFD7EFE2);
  static const sidebarMuted = Color(0xFF9CC8B2);
  static const redSoft = Color(0xFFFDECEC);
}

/// [compact] comes from Settings: tighter density everywhere.
ThemeData buildAppTheme({bool compact = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.emerald,
    primary: AppColors.emerald,
    surface: AppColors.card,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    visualDensity: compact
        ? const VisualDensity(horizontal: -2, vertical: -2)
        : VisualDensity.standard,
    listTileTheme: ListTileThemeData(dense: compact),
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.emerald, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.emerald,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: const BorderSide(color: AppColors.border),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.mint,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.emeraldDark
              : AppColors.muted,
        ),
      ),
    ),
  );
}
