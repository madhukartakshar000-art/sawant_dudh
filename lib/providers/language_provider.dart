import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const _key = 'app_language';
  String _languageCode = 'en'; // default

  String get languageCode => _languageCode;

  Locale get locale => Locale(_languageCode);

  bool get isLanguageSet => _languageCode != 'en' || _wasExplicitlySet;
  bool _wasExplicitlySet = false;

  LanguageProvider() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null) {
      _languageCode = saved;
      _wasExplicitlySet = true;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    _languageCode = code;
    _wasExplicitlySet = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
  }

  /// Returns true if language was NEVER set (first launch)
  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) == null;
  }
}
