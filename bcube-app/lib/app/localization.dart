import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// German only for now. To add a language: add `lib/l10n/app_<lang>.arb` and its locale here.
const appLocale = Locale('de', 'AT');

/// Use this list for every MaterialApp (app and widget tests), not
/// `AppLocalizations.localizationsDelegates`: the generated list still points at the
/// pre-3.47 delegates from flutter_localizations, which do not serve `material_ui` widgets.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
