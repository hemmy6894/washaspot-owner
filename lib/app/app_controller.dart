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
  String subscriptionStatus = 'PENDING';
  bool isSubscriptionExpired = true;
  bool get hasSubscriptionAccess =>
      subscriptionStatus == 'ACTIVE' && !isSubscriptionExpired;
  bool isSetupComplete = true;
  int setupStep = 0;
  int homeRefreshVersion = 0;
  int locationsRefreshVersion = 0;
  int navigationRequestVersion = 0;
  int requestedTabIndex = 0;
  String? sessionRestoreErrorMessageKey;
  bool entryLinkConsumed = false;

  void signIn(OwnerProfile profile) {
    owner = profile;
    subscriptionStatus = 'PENDING';
    isSubscriptionExpired = true;
    notifyListeners();
  }

  void signOut() {
    owner = null;
    subscriptionStatus = 'PENDING';
    isSubscriptionExpired = true;
    notifyListeners();
  }

  void returnToSignInFromEntryLink() {
    entryLinkConsumed = true;
    signOut();
  }

  void setSubscriptionStatus(String status) {
    final isActive = status == 'ACTIVE';
    if (subscriptionStatus == status && isSubscriptionExpired == !isActive) {
      return;
    }
    subscriptionStatus = status;
    isSubscriptionExpired = !isActive;
    notifyListeners();
  }

  void refreshHomeAfterPayment() {
    homeRefreshVersion++;
    notifyListeners();
  }

  void openLocationsAfterSave() {
    locationsRefreshVersion++;
    notifyListeners();
  }

  void requestTab(int index) {
    requestedTabIndex = index;
    navigationRequestVersion++;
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
    subscriptionStatus = isExpired ? 'EXPIRED' : 'ACTIVE';
    notifyListeners();
  }
}
