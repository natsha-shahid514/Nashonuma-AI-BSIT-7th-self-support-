import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_language.dart';

/// Small key-value settings stored on the device (no child data is stored here).
class PreferencesService extends ChangeNotifier {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboardingComplete = 'onboarding_complete_v1';
  static const _kLanguage = 'language_v1';

  static Future<PreferencesService> create() async =>
      PreferencesService(await SharedPreferences.getInstance());

  bool get onboardingComplete => _prefs.getBool(_kOnboardingComplete) ?? false;

  Future<void> setOnboardingComplete(bool value) => _prefs.setBool(_kOnboardingComplete, value);

  /// The language the app is shown in. English until the user changes it.
  AppLanguage get language => AppLanguage.fromCode(_prefs.getString(_kLanguage));

  Future<void> setLanguage(AppLanguage value) async {
    if (value == language) return;
    await _prefs.setString(_kLanguage, value.code);
    notifyListeners();
  }
}
