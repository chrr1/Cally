import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global singleton to synchronize theme state across all tabs/screens.
class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController._();
  ThemeController._();

  static const String _prefKey = 'app_theme_is_dark';
  bool _isDarkMode = false; // Default awal jika belum ada setting tersimpan
  bool get isDarkMode => _isDarkMode;

  /// Inisialisasi tema tersimpan dari memori lokal (SharedPreferences)
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isDarkMode = prefs.getBool(_prefKey) ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading theme preference: $e');
    }
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _savePreference();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode != value) {
      _isDarkMode = value;
      notifyListeners();
      await _savePreference();
    }
  }

  Future<void> _savePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, _isDarkMode);
    } catch (e) {
      debugPrint('Error saving theme preference: $e');
    }
  }
}

