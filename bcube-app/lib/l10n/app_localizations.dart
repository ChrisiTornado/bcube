import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de')];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'bcube'**
  String get appTitle;

  /// No description provided for @tabStudios.
  ///
  /// In de, this message translates to:
  /// **'Cubes'**
  String get tabStudios;

  /// No description provided for @tabMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get tabMap;

  /// No description provided for @tabBookings.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get tabBookings;

  /// No description provided for @tabCalendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get tabCalendar;

  /// No description provided for @tabSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get tabSettings;

  /// No description provided for @tabAdminStudios.
  ///
  /// In de, this message translates to:
  /// **'Studios'**
  String get tabAdminStudios;

  /// No description provided for @tabUsers.
  ///
  /// In de, this message translates to:
  /// **'Nutzer'**
  String get tabUsers;

  /// No description provided for @comingSoonTitle.
  ///
  /// In de, this message translates to:
  /// **'Bald verfügbar'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonMessage.
  ///
  /// In de, this message translates to:
  /// **'Dieser Bereich wird gerade gebaut.'**
  String get comingSoonMessage;

  /// No description provided for @loadingSession.
  ///
  /// In de, this message translates to:
  /// **'Sitzung wird geladen …'**
  String get loadingSession;

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @errorTitle.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen'**
  String get errorTitle;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit deinem bcube-Konto an.'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get passwordLabel;

  /// No description provided for @loginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginButton;

  /// No description provided for @validationEmail.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine gültige E-Mail-Adresse ein.'**
  String get validationEmail;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib dein Passwort ein.'**
  String get validationPasswordRequired;

  /// No description provided for @showPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get hidePassword;

  /// No description provided for @settingsAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get settingsAccount;

  /// No description provided for @roleUser.
  ///
  /// In de, this message translates to:
  /// **'Nutzer'**
  String get roleUser;

  /// No description provided for @roleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Administrator'**
  String get roleAdmin;

  /// No description provided for @logout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// No description provided for @serverSection.
  ///
  /// In de, this message translates to:
  /// **'Serververbindung'**
  String get serverSection;

  /// No description provided for @serverHint.
  ///
  /// In de, this message translates to:
  /// **'Nur in Debug-Builds sichtbar. Leer lassen, um den Standard-Server zu verwenden.'**
  String get serverHint;

  /// No description provided for @serverCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuell: {url}'**
  String serverCurrent(String url);

  /// No description provided for @serverFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Server-URL, z. B. http://192.168.0.95:4200'**
  String get serverFieldLabel;

  /// No description provided for @serverInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine gültige http(s)-Adresse ein.'**
  String get serverInvalid;

  /// No description provided for @serverSaved.
  ///
  /// In de, this message translates to:
  /// **'Server gespeichert.'**
  String get serverSaved;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @reset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get reset;

  /// No description provided for @paginationPrevious.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get paginationPrevious;

  /// No description provided for @paginationNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get paginationNext;

  /// No description provided for @paginationPage.
  ///
  /// In de, this message translates to:
  /// **'Seite {current} von {total}'**
  String paginationPage(int current, int total);

  /// No description provided for @paginationLoading.
  ///
  /// In de, this message translates to:
  /// **'Neue Seite wird geladen'**
  String get paginationLoading;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Die Serververbindung konnte nicht hergestellt werden.'**
  String get errorNetwork;

  /// No description provided for @errorUnauthorized.
  ///
  /// In de, this message translates to:
  /// **'Die Sitzung ist nicht mehr gültig.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In de, this message translates to:
  /// **'Du hast keine Berechtigung für diese Aktion.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Die angeforderten Daten wurden nicht gefunden.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In de, this message translates to:
  /// **'Die Aktion konnte wegen eines Konflikts nicht ausgeführt werden.'**
  String get errorConflict;

  /// No description provided for @errorBadRequest.
  ///
  /// In de, this message translates to:
  /// **'Die Anfrage konnte nicht verarbeitet werden.'**
  String get errorBadRequest;

  /// No description provided for @errorInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Die eingegebenen Daten sind ungültig.'**
  String get errorInvalidInput;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anfragen in kurzer Zeit. Bitte versuche es gleich erneut.'**
  String get errorTooManyRequests;

  /// No description provided for @errorServer.
  ///
  /// In de, this message translates to:
  /// **'Der Server ist momentan nicht verfügbar.'**
  String get errorServer;

  /// No description provided for @errorDecoding.
  ///
  /// In de, this message translates to:
  /// **'Die Serverdaten konnten nicht verarbeitet werden.'**
  String get errorDecoding;

  /// No description provided for @errorUnknown.
  ///
  /// In de, this message translates to:
  /// **'Die Anfrage konnte nicht abgeschlossen werden.'**
  String get errorUnknown;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
