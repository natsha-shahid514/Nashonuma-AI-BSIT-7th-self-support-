import 'package:material_ui/material_ui.dart';

import 'urdu_strings.dart';

/// Looks up [english] in the Urdu dictionary when [locale] is Urdu, and fills
/// `{name}` placeholders from [args].
///
/// English text is the lookup key, so a string without a translation simply
/// shows in English instead of failing. `test/translation_coverage_test.dart`
/// checks that every string passed to `tr` has an Urdu entry.
String translate(Locale locale, String english, [Map<String, Object>? args]) {
  var text = locale.languageCode == 'ur' ? (urduStrings[english] ?? english) : english;
  if (args != null) {
    args.forEach((key, value) => text = text.replaceAll('{$key}', '$value'));
  }
  return text;
}

/// A function that translates one string; `context.tr` has this shape.
typedef Translator = String Function(String english, [Map<String, Object>? args]);

/// Leaves text in English, only filling in placeholders. The default for code that has no context.
String englishText(String english, [Map<String, Object>? args]) => translate(const Locale('en'), english, args);

extension TranslateContext on BuildContext {
  /// The text in the app's current language. English is the default; see [translate].
  String tr(String english, [Map<String, Object>? args]) =>
      translate(Localizations.localeOf(this), english, args);

  /// True when the app is showing Urdu (and so laying out right to left).
  bool get isUrdu => Localizations.localeOf(this).languageCode == 'ur';
}
