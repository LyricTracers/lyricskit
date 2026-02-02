import 'package:flutter/material.dart';

final lyricAppTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6366F1),
    primary: const Color(0xFF6366F1),
    primaryContainer: const Color(0xEEDFDEFF),
    secondary: const Color(0xFF818CF8),
    secondaryContainer: const Color(0xFFE0E7FF),
    surface: const Color(0xFFFAFAFA),
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onSurface: const Color(0xFF1F2937),
    outline: const Color(0xFFE5E7EB),
    outlineVariant: const Color(0xFF9CA3AF),
  ),
  primaryColor: const Color(0xFF6366F1),
  primaryColorLight: const Color(0xEEDFDEFF),
  primaryColorDark: const Color(0xFF4F46E5),
  scaffoldBackgroundColor: const Color(0xFFFAFAFA),
  cardColor: Colors.white.withValues(alpha: .95),
  dividerColor: const Color(0xFFE5E7EB),

  textTheme: const TextTheme(
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    labelSmall: TextStyle(fontSize: 12, height: 1.2),
    headlineSmall: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.6,
    ),
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF4F46E5);
        }
        if (states.contains(WidgetState.hovered)) {
          return const Color(0xFF818CF8);
        }
        return const Color(0xFF6366F1);
      }),
      foregroundColor: WidgetStateProperty.all(Colors.white),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
      textStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
  ),

  textButtonTheme: TextButtonThemeData(
    style: ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF4F46E5);
        }
        if (states.contains(WidgetState.hovered)) {
          return const Color(0xFF818CF8);
        }
        return const Color(0xFF6366F1);
      }),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      textStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
  ),

  outlinedButtonTheme: OutlinedButtonThemeData(
    style: ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF4F46E5);
        }
        if (states.contains(WidgetState.hovered)) {
          return const Color(0xFF818CF8);
        }
        return const Color(0xFF6366F1);
      }),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const BorderSide(color: Color(0xFF4F46E5), width: 2);
        }
        if (states.contains(WidgetState.hovered)) {
          return const BorderSide(color: Color(0xFF818CF8), width: 2);
        }
        return const BorderSide(color: Color(0xFF6366F1), width: 1);
      }),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      textStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
  ),

  chipTheme: ChipThemeData(
    backgroundColor: const Color(0xFFF3F4F6),
    selectedColor: const Color(0xFF6366F1),
    disabledColor: const Color(0xFFE5E7EB),
    checkmarkColor: Colors.white,
    labelStyle: const TextStyle(color: Color(0xFF1F2937), fontSize: 14),
    secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 14),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    side: const BorderSide(color: Color(0xFFE5E7EB)),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),

  iconButtonTheme: IconButtonThemeData(
    style: ButtonStyle(
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF4F46E5);
        }
        return const Color(0xFF6366F1);
      }),
      iconSize: WidgetStateProperty.all(24),
      padding: WidgetStateProperty.all(const EdgeInsets.all(12)),
    ),
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .8),
    hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
    labelStyle: const TextStyle(color: Color(0xFF6366F1), fontSize: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  ),

  sliderTheme: SliderThemeData(
    activeTrackColor: const Color(0xFF6366F1),
    inactiveTrackColor: const Color(0xFFE5E7EB),
    thumbColor: const Color(0xFF6366F1),
    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
    trackHeight: 4,
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFFAFAFA),
    elevation: 0,
    titleTextStyle: TextStyle(
      color: Color(0xFF1F2937),
      fontSize: 18,
      fontWeight: FontWeight.w600,
    ),
    iconTheme: IconThemeData(color: Color(0xFF6366F1)),
  ),

  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: Color(0xFFFFFFFF),
    selectedItemColor: Color(0xFF6366F1),
    unselectedItemColor: Color(0xFF9CA3AF),
    selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    unselectedLabelStyle: TextStyle(fontSize: 12),
    elevation: 2,
    type: BottomNavigationBarType.fixed,
  ),

  visualDensity: VisualDensity.adaptivePlatformDensity,
  splashColor: const Color(0xFF6366F1).withValues(alpha: .1),
  highlightColor: const Color(0xFF6366F1).withValues(alpha: .05),
);
