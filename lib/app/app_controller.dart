import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/data/owner_repositories.dart';

class AppController extends ChangeNotifier {
  AppController(this._preferences) {
    final themeName = _preferences.getString('owner_theme') ?? 'system';
    themeMode = switch (themeName) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    languageCode = _preferences.getString('owner_language') ?? 'en';
    setupStep = _preferences.getInt('owner_setup_step') ?? 0;
    isSetupComplete = _preferences.getBool('owner_setup_complete') ?? true;
  }

  final SharedPreferences _preferences;

  ThemeMode themeMode = ThemeMode.system;
  String languageCode = 'en';
  OwnerProfile? owner;
  bool isSubscriptionExpired = false;
  bool isSetupComplete = true;
  int setupStep = 0;

  void signIn(OwnerProfile profile) {
    owner = profile;
    notifyListeners();
  }

  void signOut() {
    owner = null;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _preferences.setString('owner_theme', value);
    notifyListeners();
  }

  Future<void> setLanguageCode(String value) async {
    languageCode = value;
    await _preferences.setString('owner_language', value);
    notifyListeners();
  }

  void previewSetup(bool isComplete) {
    isSetupComplete = isComplete;
    setupStep = 0;
    _preferences.setBool('owner_setup_complete', isComplete);
    _preferences.setInt('owner_setup_step', 0);
    notifyListeners();
  }

  Future<void> completeSetupStep() async {
    if (setupStep < 3) {
      setupStep++;
    }
    if (setupStep == 3) {
      isSetupComplete = true;
    }
    await _preferences.setInt('owner_setup_step', setupStep);
    await _preferences.setBool('owner_setup_complete', isSetupComplete);
    notifyListeners();
  }

  void previewExpiredAccess(bool isExpired) {
    isSubscriptionExpired = isExpired;
    notifyListeners();
  }
}

