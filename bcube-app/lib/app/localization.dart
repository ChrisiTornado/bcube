import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// The default (German) locale, e.g. for tests. The app follows [appLocaleProvider] (language.dart);
/// a new language needs `lib/l10n/app_<lang>.arb` and an entry in [AppLanguage].
const appLocale = Locale('de', 'AT');

const englishLocale = Locale('en');

/// Use this list for every MaterialApp (app and widget tests), not
/// `AppLocalizations.localizationsDelegates`: the generated list still points at the
/// pre-3.47 delegates from flutter_localizations, which do not serve `material_ui` widgets.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
