import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide choices: dark mode and language. Saved on the device.
class SettingsController extends ChangeNotifier {
  SettingsController() {
    _load();
  }

  static const _themeKey = 'theme_dark';
  static const _langKey = 'language';

  bool isDark = false;
  String language = 'en';

  ThemeMode get themeMode => isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isDark = prefs.getBool(_themeKey) ?? false;
      language = prefs.getString(_langKey) ?? 'en';
      notifyListeners();
    } catch (_) {
      // Defaults are fine.
    }
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    notifyListeners();
    await _save((p) => p.setBool(_themeKey, isDark));
  }

  Future<void> setLanguage(String code) async {
    language = code;
    notifyListeners();
    await _save((p) => p.setString(_langKey, code));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {
      // Not saving is not fatal.
    }
  }
}
