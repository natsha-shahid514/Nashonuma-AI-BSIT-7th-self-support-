import 'package:shared_preferences/shared_preferences.dart';

/// Small key-value settings stored on the device (no child data is stored here).
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboardingComplete = 'onboarding_complete_v1';

  static Future<PreferencesService> create() async =>
      PreferencesService(await SharedPreferences.getInstance());

  bool get onboardingComplete => _prefs.getBool(_kOnboardingComplete) ?? false;

  Future<void> setOnboardingComplete(bool value) =>
      _prefs.setBool(_kOnboardingComplete, value);
}
