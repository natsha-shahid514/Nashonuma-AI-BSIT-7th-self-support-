import 'package:material_ui/material_ui.dart';

/// The languages the app can be shown in.
enum AppLanguage {
  english('en', 'English'),
  urdu('ur', 'اردو');

  const AppLanguage(this.code, this.nativeName);

  /// ISO 639-1 code, also what is stored in the preferences.
  final String code;

  /// The language's name in its own script, shown in the language picker.
  final String nativeName;

  Locale get locale => Locale(code);

  bool get isRtl => this == urdu;

  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => english);

  static const supportedLocales = [Locale('en'), Locale('ur')];
}
