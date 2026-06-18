import 'package:flutter/material.dart';

class AppThemes {
  // Calming green is default
  static const Color defaultSeedColor = Color(0xFF0D6E49);

  static ThemeData buildTheme({
    required ColorScheme colorScheme,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      sliderTheme: const SliderThemeData(
        showValueIndicator: ShowValueIndicator.onDrag,
      ),
    );
  }

  // Predefined custom color choices for user settings
  static const List<Map<String, dynamic>> presetColors = [
    {'name': 'Green', 'value': 0xFF0D6E49},
    {'name': 'Teal', 'value': 0xFF006A60},
    {'name': 'Blue', 'value': 0xFF005FAF},
    {'name': 'Purple', 'value': 0xFF7042C0},
    {'name': 'Orange', 'value': 0xFF8B5000},
    {'name': 'Rose', 'value': 0xFF9C3959},
  ];
}
