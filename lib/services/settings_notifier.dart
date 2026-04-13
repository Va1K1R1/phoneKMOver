import 'package:flutter/material.dart';

class SettingsNotifier extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  double _globalMouseSensitivity = 1.0;
  bool _hapticEnabled = true;
  String _language = 'en';

  ThemeMode get themeMode => _themeMode;
  double get globalMouseSensitivity => _globalMouseSensitivity;
  bool get hapticEnabled => _hapticEnabled;
  String get language => _language;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setGlobalMouseSensitivity(double value) {
    _globalMouseSensitivity = value;
    notifyListeners();
  }

  void setHapticEnabled(bool value) {
    _hapticEnabled = value;
    notifyListeners();
  }

  void setLanguage(String lang) {
    _language = lang;
    notifyListeners();
  }
}
