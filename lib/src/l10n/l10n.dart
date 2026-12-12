import 'package:flutter_template/src/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:flutter_template/src/l10n/generated/app_localizations.dart';

/// Shorthand for the current translations.
///
/// `context.l10n.notesTitle` rather than
/// `AppLocalizations.of(context)!.notesTitle` at ~200 call sites.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The locales this app ships translations for.
///
/// Exposed as a constant so Settings can build its picker from the same list
/// `MaterialApp` is configured with — one source of truth, so adding a locale is
/// a single ARB file plus a rebuild.
abstract final class AppLocales {
  static const supported = AppLocalizations.supportedLocales;

  /// What `MaterialApp.localizationsDelegates` is given, everywhere.
  ///
  /// Not the generated `AppLocalizations.localizationsDelegates`: `gen-l10n`
  /// fills that list with the delegates from `flutter_localizations`, which
  /// localise the Material library inside the Flutter SDK. The app builds on
  /// `package:material_ui`, a separate copy with its own `MaterialLocalizations`
  /// type, so those delegates leave every non-English locale with no Material
  /// strings at all. These are `material_ui`'s — Material, Cupertino and
  /// widgets in one list. → 0013-R14
  static const delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// Shown in the language picker. Each name is written in its own language,
  /// which is the convention users expect.
  static const names = <String, String>{'en': 'English', 'es': 'Español'};

  static String nameOf(Locale locale) =>
      names[locale.languageCode] ?? locale.languageCode;
}
