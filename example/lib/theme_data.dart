import 'package:flutter/material.dart';

final lyricAppTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF8B7355),
    primary: const Color(0xFF8B7355),
    primaryContainer: const Color(0xFFD4C8B8),
    secondary: const Color(0xFF8B7355),
    secondaryContainer: const Color(0xFFD4C8B8),
    surface: const Color(0xFFF9F7F4),
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onSurface: const Color(0xFF5A4B36),
    outline: const Color(0xFFE8E2D8),
    outlineVariant: const Color(0xFFA6967D),
  ),
  primaryColor: const Color(0xFF8B7355),
  primaryColorLight: const Color(0xFFD4C8B8),
  primaryColorDark: const Color(0xFF6D5A40),
  scaffoldBackgroundColor: const Color(0xFFF9F7F4),
  cardColor: Colors.white.withValues(alpha: .85),
  dividerColor: const Color(0xFFE8E2D8),
  // -------------------------- 2. 文本样式配置（治愈感核心）
  textTheme: const TextTheme(
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      height: 1.3,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    labelSmall: TextStyle(fontSize: 12, height: 1.2),
    headlineSmall: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      height: 1.6,
    ),
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF6D5A40);
        }
        if (states.contains(WidgetState.hovered)) {
          return const Color(0xFFD4C8B8);
        }
        return const Color(0xFF8B7355);
      }),
      foregroundColor: WidgetStateProperty.all(Colors.white),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      textStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
      ),
    ),
  ),

  iconButtonTheme: IconButtonThemeData(
    style: ButtonStyle(
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return const Color(0xFF6D5A40);
        }
        return const Color(0xFF8B7355);
      }),
      iconSize: WidgetStateProperty.all(24),
      padding: WidgetStateProperty.all(const EdgeInsets.all(8)),
    ),
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .7),
    hintStyle: const TextStyle(color: Color(0xFFA6967D), fontSize: 14),
    labelStyle: const TextStyle(color: Color(0xFF8B7355), fontSize: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFE8E2D8)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFF8B7355)),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  ),

  sliderTheme: SliderThemeData(
    activeTrackColor: const Color(0xFF8B7355),
    inactiveTrackColor: const Color(0xFFE8E2D8),
    thumbColor: const Color(0xFF8B7355),
    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
    trackHeight: 3,
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFF9F7F4),
    elevation: 0.5,
    titleTextStyle: TextStyle(
      color: Color(0xFF5A4B36),
      fontSize: 16,
      fontWeight: FontWeight.w500,
    ),
    iconTheme: IconThemeData(color: Color(0xFF8B7355)),
  ),

  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: Color(0xFFF9F7F4),
    selectedItemColor: Color(0xFF8B7355),
    unselectedItemColor: Color(0xFFA6967D),
    selectedLabelStyle: TextStyle(fontSize: 12),
    unselectedLabelStyle: TextStyle(fontSize: 12),
    elevation: 0.5,
  ),

  visualDensity: VisualDensity.adaptivePlatformDensity,
  splashColor: const Color(0xFFD4C8B8).withValues(alpha: .3),
  highlightColor: Colors.transparent,
);
