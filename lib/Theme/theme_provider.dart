import 'package:flutter/material.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light; // Default to light mode

  // Getter for the current theme mode
  ThemeMode get themeMode => _themeMode;

  // Method to toggle the theme
  void toggleTheme(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners(); // Notify widgets to rebuild with the new theme
  }
}