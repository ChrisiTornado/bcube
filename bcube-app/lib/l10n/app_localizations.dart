import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// No description provided for @bookingStatusInSession.
  ///
  /// In de, this message translates to:
  /// **'In Session'**
  String get bookingStatusInSession;

  /// No description provided for @visitEnterCodeFirst.
  ///
  /// In de, this message translates to:
  /// **'Gib deinen Zutrittscode an der Tür ein, dann kannst du einchecken.'**
  String get visitEnterCodeFirst;

  /// No description provided for @adminUserData.
  ///
  /// In de, this message translates to:
  /// **'Kontodaten'**
  String get adminUserData;

  /// No description provided for @adminUserEmailVerified.
  ///
  /// In de, this message translates to:
  /// **'E-Mail bestätigt'**
  String get adminUserEmailVerified;

  /// No description provided for @adminUserYes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get adminUserYes;

  /// No description provided for @adminUserNo.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get adminUserNo;

  /// No description provided for @adminUserSignIn.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung mit'**
  String get adminUserSignIn;

  /// No description provided for @adminUserLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get adminUserLanguage;

  /// No description provided for @adminUserBookings.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get adminUserBookings;

  /// No description provided for @adminUserNoBookings.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen.'**
  String get adminUserNoBookings;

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

  /// No description provided for @loginBrowseAsGuest.
  ///
  /// In de, this message translates to:
  /// **'Ohne Anmeldung umsehen'**
  String get loginBrowseAsGuest;

  /// No description provided for @guestBookingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um deine Buchungen zu sehen'**
  String get guestBookingsTitle;

  /// No description provided for @guestBookingsMessage.
  ///
  /// In de, this message translates to:
  /// **'Nach der Anmeldung findest du hier alle deine geplanten und vergangenen Cube-Sessions.'**
  String get guestBookingsMessage;

  /// No description provided for @guestCalendarTitle.
  ///
  /// In de, this message translates to:
  /// **'Deine Sessions im Kalender'**
  String get guestCalendarTitle;

  /// No description provided for @guestCalendarMessage.
  ///
  /// In de, this message translates to:
  /// **'Nach der Anmeldung siehst du hier deine geplanten und vergangenen Cube-Sessions im Kalender.'**
  String get guestCalendarMessage;

  /// No description provided for @guestSettingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht angemeldet'**
  String get guestSettingsTitle;

  /// No description provided for @guestSettingsMessage.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an oder erstelle ein Konto, um Cubes zu buchen und deine Buchungen zu sehen.'**
  String get guestSettingsMessage;

  /// No description provided for @bookingSignInToBook.
  ///
  /// In de, this message translates to:
  /// **'Zum Buchen anmelden'**
  String get bookingSignInToBook;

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

  /// No description provided for @loginForgotPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort vergessen?'**
  String get loginForgotPassword;

  /// No description provided for @loginOr.
  ///
  /// In de, this message translates to:
  /// **'oder'**
  String get loginOr;

  /// No description provided for @loginWithGoogle.
  ///
  /// In de, this message translates to:
  /// **'Mit Google anmelden'**
  String get loginWithGoogle;

  /// No description provided for @loginNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Konto?'**
  String get loginNoAccount;

  /// No description provided for @loginRegisterLink.
  ///
  /// In de, this message translates to:
  /// **'Registrieren'**
  String get loginRegisterLink;

  /// No description provided for @googleErrorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung mit Google ist fehlgeschlagen.'**
  String get googleErrorGeneric;

  /// No description provided for @googleErrorEmailUnverified.
  ///
  /// In de, this message translates to:
  /// **'Deine Google-E-Mail-Adresse ist nicht bestätigt.'**
  String get googleErrorEmailUnverified;

  /// No description provided for @registerTitle.
  ///
  /// In de, this message translates to:
  /// **'Registrieren'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Erstelle dein bcube-Konto.'**
  String get registerSubtitle;

  /// No description provided for @registerAcceptTerms.
  ///
  /// In de, this message translates to:
  /// **'Ich stimme den AGB und der Datenschutzerklärung zu.'**
  String get registerAcceptTerms;

  /// No description provided for @registerReadTerms.
  ///
  /// In de, this message translates to:
  /// **'AGB lesen'**
  String get registerReadTerms;

  /// No description provided for @registerTermsRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte stimme den AGB und der Datenschutzerklärung zu.'**
  String get registerTermsRequired;

  /// No description provided for @registerButton.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get registerButton;

  /// No description provided for @registerHaveAccount.
  ///
  /// In de, this message translates to:
  /// **'Schon ein Konto?'**
  String get registerHaveAccount;

  /// No description provided for @registerLoginLink.
  ///
  /// In de, this message translates to:
  /// **'Einloggen'**
  String get registerLoginLink;

  /// No description provided for @firstNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Vorname'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Nachname'**
  String get lastNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In de, this message translates to:
  /// **'Telefonnummer'**
  String get phoneLabel;

  /// No description provided for @validationFirstName.
  ///
  /// In de, this message translates to:
  /// **'Vorname ist erforderlich.'**
  String get validationFirstName;

  /// No description provided for @validationLastName.
  ///
  /// In de, this message translates to:
  /// **'Nachname ist erforderlich.'**
  String get validationLastName;

  /// No description provided for @validationPhone.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine gültige Telefonnummer ein.'**
  String get validationPhone;

  /// No description provided for @validationPasswordLength.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort muss mindestens 8 Zeichen lang sein.'**
  String get validationPasswordLength;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get validationPasswordMismatch;

  /// No description provided for @validationCode.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib den 6-stelligen Code ein.'**
  String get validationCode;

  /// No description provided for @resetTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort zurücksetzen'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Gib deine E-Mail-Adresse ein, wir senden dir einen 6-stelligen Code.'**
  String get resetSubtitle;

  /// No description provided for @resetSendCode.
  ///
  /// In de, this message translates to:
  /// **'Code senden'**
  String get resetSendCode;

  /// No description provided for @resetCodeTitle.
  ///
  /// In de, this message translates to:
  /// **'Code eingeben'**
  String get resetCodeTitle;

  /// No description provided for @resetCodeSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wir haben einen 6-stelligen Code an {email} gesendet.'**
  String resetCodeSubtitle(String email);

  /// No description provided for @resetCodeLabel.
  ///
  /// In de, this message translates to:
  /// **'Bestätigungscode'**
  String get resetCodeLabel;

  /// No description provided for @resetVerifyCode.
  ///
  /// In de, this message translates to:
  /// **'Code bestätigen'**
  String get resetVerifyCode;

  /// No description provided for @resetResendCode.
  ///
  /// In de, this message translates to:
  /// **'Code erneut senden'**
  String get resetResendCode;

  /// No description provided for @resetNewPasswordTitle.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort'**
  String get resetNewPasswordTitle;

  /// No description provided for @resetNewPasswordSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wähle ein neues, sicheres Passwort für deinen Account.'**
  String get resetNewPasswordSubtitle;

  /// No description provided for @newPasswordLabel.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get confirmPasswordLabel;

  /// No description provided for @resetSavePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort speichern'**
  String get resetSavePassword;

  /// No description provided for @resetRestartTitle.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen neu starten'**
  String get resetRestartTitle;

  /// No description provided for @resetRestartMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Vorgang ist abgelaufen. Bitte fordere einen neuen Code an.'**
  String get resetRestartMessage;

  /// No description provided for @resetRestart.
  ///
  /// In de, this message translates to:
  /// **'Neuen Code anfordern'**
  String get resetRestart;

  /// No description provided for @completeProfileTitle.
  ///
  /// In de, this message translates to:
  /// **'Profil vervollständigen'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Für Buchungen brauchen wir noch ein paar Angaben.'**
  String get completeProfileSubtitle;

  /// No description provided for @completeProfileSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern und weiter'**
  String get completeProfileSave;

  /// No description provided for @profileSaved.
  ///
  /// In de, this message translates to:
  /// **'Profil gespeichert.'**
  String get profileSaved;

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

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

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

  /// No description provided for @studiosLoading.
  ///
  /// In de, this message translates to:
  /// **'Cubes werden geladen …'**
  String get studiosLoading;

  /// No description provided for @studiosEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Cubes'**
  String get studiosEmptyTitle;

  /// No description provided for @studiosEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Sobald ein Cube buchbar ist, findest du ihn hier.'**
  String get studiosEmptyMessage;

  /// No description provided for @pricePerHour.
  ///
  /// In de, this message translates to:
  /// **'{price} / Std.'**
  String pricePerHour(String price);

  /// No description provided for @studioAbout.
  ///
  /// In de, this message translates to:
  /// **'Über den Cube'**
  String get studioAbout;

  /// No description provided for @studioImageSemantics.
  ///
  /// In de, this message translates to:
  /// **'Bild {index} von {count}'**
  String studioImageSemantics(int index, int count);

  /// No description provided for @studioCloseImage.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get studioCloseImage;

  /// No description provided for @calendarPreviousMonth.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get calendarPreviousMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get calendarNextMonth;

  /// No description provided for @bookingSectionTitle.
  ///
  /// In de, this message translates to:
  /// **'Termin wählen'**
  String get bookingSectionTitle;

  /// No description provided for @bookingFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get bookingFrom;

  /// No description provided for @bookingUntil.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get bookingUntil;

  /// No description provided for @bookingBookedTimes.
  ///
  /// In de, this message translates to:
  /// **'Bereits belegt'**
  String get bookingBookedTimes;

  /// No description provided for @bookingDayFree.
  ///
  /// In de, this message translates to:
  /// **'An diesem Tag ist noch alles frei.'**
  String get bookingDayFree;

  /// No description provided for @bookingAvailabilityError.
  ///
  /// In de, this message translates to:
  /// **'Belegte Zeiten konnten nicht geladen werden. Ohne sie kann nicht gebucht werden.'**
  String get bookingAvailabilityError;

  /// No description provided for @bookingProblemDayInPast.
  ///
  /// In de, this message translates to:
  /// **'Buchungen in der Vergangenheit sind nicht möglich.'**
  String get bookingProblemDayInPast;

  /// No description provided for @bookingProblemBeyondHorizon.
  ///
  /// In de, this message translates to:
  /// **'So weit im Voraus kann noch nicht gebucht werden.'**
  String get bookingProblemBeyondHorizon;

  /// No description provided for @bookingProblemFullyBooked.
  ///
  /// In de, this message translates to:
  /// **'Dieser Tag ist bereits ausgebucht.'**
  String get bookingProblemFullyBooked;

  /// No description provided for @bookingProblemEndNotAfterStart.
  ///
  /// In de, this message translates to:
  /// **'Die Endzeit muss nach der Startzeit liegen.'**
  String get bookingProblemEndNotAfterStart;

  /// No description provided for @bookingProblemStartTooSoon.
  ///
  /// In de, this message translates to:
  /// **'Buchungen sind bis spätestens {minutes} Minuten vor Beginn möglich.'**
  String bookingProblemStartTooSoon(int minutes);

  /// No description provided for @bookingProblemOverlap.
  ///
  /// In de, this message translates to:
  /// **'Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung.'**
  String get bookingProblemOverlap;

  /// No description provided for @bookingNotBookable.
  ///
  /// In de, this message translates to:
  /// **'Dieser Cube kann gerade nicht gebucht werden.'**
  String get bookingNotBookable;

  /// No description provided for @bookingContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get bookingContinue;

  /// No description provided for @bookingPickTime.
  ///
  /// In de, this message translates to:
  /// **'{label} wählen'**
  String bookingPickTime(String label);

  /// No description provided for @durationHours.
  ///
  /// In de, this message translates to:
  /// **'{hours} Std.'**
  String durationHours(int hours);

  /// No description provided for @durationMinutes.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min.'**
  String durationMinutes(int minutes);

  /// No description provided for @checkoutTitle.
  ///
  /// In de, this message translates to:
  /// **'Buchung prüfen'**
  String get checkoutTitle;

  /// No description provided for @checkoutStudio.
  ///
  /// In de, this message translates to:
  /// **'Cube'**
  String get checkoutStudio;

  /// No description provided for @checkoutDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get checkoutDate;

  /// No description provided for @checkoutTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit'**
  String get checkoutTime;

  /// No description provided for @checkoutDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get checkoutDuration;

  /// No description provided for @checkoutTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get checkoutTotal;

  /// No description provided for @checkoutBook.
  ///
  /// In de, this message translates to:
  /// **'Jetzt buchen'**
  String get checkoutBook;

  /// No description provided for @checkoutPaymentTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlung offen'**
  String get checkoutPaymentTitle;

  /// No description provided for @checkoutPaymentMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Termin ist für dich reserviert, aber noch nicht bezahlt ({amount}). Schließe die Zahlung ab oder verwirf die Buchung, um den Termin wieder freizugeben.'**
  String checkoutPaymentMessage(String amount);

  /// No description provided for @checkoutDiscard.
  ///
  /// In de, this message translates to:
  /// **'Buchung verwerfen'**
  String get checkoutDiscard;

  /// No description provided for @checkoutDiscarded.
  ///
  /// In de, this message translates to:
  /// **'Die Buchung wurde verworfen.'**
  String get checkoutDiscarded;

  /// No description provided for @checkoutBookPaid.
  ///
  /// In de, this message translates to:
  /// **'Zahlungspflichtig buchen'**
  String get checkoutBookPaid;

  /// No description provided for @checkoutDiscount.
  ///
  /// In de, this message translates to:
  /// **'Gutschein {code}'**
  String checkoutDiscount(String code);

  /// No description provided for @checkoutVoucherTitle.
  ///
  /// In de, this message translates to:
  /// **'Gutschein'**
  String get checkoutVoucherTitle;

  /// No description provided for @checkoutVoucherField.
  ///
  /// In de, this message translates to:
  /// **'Gutscheincode'**
  String get checkoutVoucherField;

  /// No description provided for @checkoutVoucherApply.
  ///
  /// In de, this message translates to:
  /// **'Einlösen'**
  String get checkoutVoucherApply;

  /// No description provided for @checkoutVoucherRemove.
  ///
  /// In de, this message translates to:
  /// **'Gutschein entfernen'**
  String get checkoutVoucherRemove;

  /// No description provided for @checkoutVoucherApplied.
  ///
  /// In de, this message translates to:
  /// **'„{code}“ angewendet: −{amount}'**
  String checkoutVoucherApplied(String code, String amount);

  /// No description provided for @checkoutVoucherInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Gutschein konnte nicht angewendet werden.'**
  String get checkoutVoucherInvalid;

  /// No description provided for @checkoutCancellationNote.
  ///
  /// In de, this message translates to:
  /// **'Kostenlos stornierbar bis {hours} Stunden vor Beginn, bis {noRefundHours} Stunden vorher werden {percent} % erstattet, danach nichts.'**
  String checkoutCancellationNote(int hours, int percent, int noRefundHours);

  /// No description provided for @checkoutHoldNote.
  ///
  /// In de, this message translates to:
  /// **'Der Termin bleibt {minutes} Minuten für dich reserviert. Danach wird er wieder freigegeben und nichts abgebucht.'**
  String checkoutHoldNote(int minutes);

  /// No description provided for @checkoutCardCheckTitle.
  ///
  /// In de, this message translates to:
  /// **'Kartenprüfung offen'**
  String get checkoutCardCheckTitle;

  /// No description provided for @checkoutCardCheckMessage.
  ///
  /// In de, this message translates to:
  /// **'Dein Gutschein deckt die Buchung vollständig ab. Zum Schutz vor Missbrauch prüfen wir trotzdem eine Karte, ohne sie zu belasten.'**
  String get checkoutCardCheckMessage;

  /// No description provided for @checkoutPay.
  ///
  /// In de, this message translates to:
  /// **'Jetzt bezahlen'**
  String get checkoutPay;

  /// No description provided for @checkoutCheckCard.
  ///
  /// In de, this message translates to:
  /// **'Karte prüfen'**
  String get checkoutCheckCard;

  /// No description provided for @checkoutPaying.
  ///
  /// In de, this message translates to:
  /// **'Zahlung läuft …'**
  String get checkoutPaying;

  /// No description provided for @checkoutConfirming.
  ///
  /// In de, this message translates to:
  /// **'Zahlung wird bestätigt …'**
  String get checkoutConfirming;

  /// No description provided for @checkoutPaymentFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Zahlung ist fehlgeschlagen. Bitte versuche es erneut.'**
  String get checkoutPaymentFailed;

  /// No description provided for @checkoutPaymentNotConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Die Zahlung konnte nicht bestätigt werden. Die Buchung wurde nicht abgeschlossen; bitte buche erneut.'**
  String get checkoutPaymentNotConfirmed;

  /// No description provided for @checkoutConfirmationPending.
  ///
  /// In de, this message translates to:
  /// **'Die Bestätigung dauert länger als erwartet. Bitte prüfe deine Buchungen in Kürze erneut.'**
  String get checkoutConfirmationPending;

  /// No description provided for @paymentsTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlungsverlauf'**
  String get paymentsTitle;

  /// No description provided for @paymentsLoading.
  ///
  /// In de, this message translates to:
  /// **'Zahlungen werden geladen …'**
  String get paymentsLoading;

  /// No description provided for @paymentsEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Zahlungen'**
  String get paymentsEmptyTitle;

  /// No description provided for @paymentsEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Sobald du einen Cube buchst, findest du die Zahlung und die Rechnung hier.'**
  String get paymentsEmptyMessage;

  /// No description provided for @paymentsInvoice.
  ///
  /// In de, this message translates to:
  /// **'Rechnung'**
  String get paymentsInvoice;

  /// No description provided for @paymentsCreditNote.
  ///
  /// In de, this message translates to:
  /// **'Gutschrift {amount}'**
  String paymentsCreditNote(String amount);

  /// No description provided for @paymentsDiscount.
  ///
  /// In de, this message translates to:
  /// **'Gutschein −{amount}'**
  String paymentsDiscount(String amount);

  /// No description provided for @paymentsRefunded.
  ///
  /// In de, this message translates to:
  /// **'Erstattet {amount}'**
  String paymentsRefunded(String amount);

  /// No description provided for @paymentStatusPending.
  ///
  /// In de, this message translates to:
  /// **'Ausstehend'**
  String get paymentStatusPending;

  /// No description provided for @paymentStatusRequiresPayment.
  ///
  /// In de, this message translates to:
  /// **'Zahlung ausstehend'**
  String get paymentStatusRequiresPayment;

  /// No description provided for @paymentStatusRequiresCardVerification.
  ///
  /// In de, this message translates to:
  /// **'Kartenprüfung ausstehend'**
  String get paymentStatusRequiresCardVerification;

  /// No description provided for @paymentStatusSucceeded.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt'**
  String get paymentStatusSucceeded;

  /// No description provided for @paymentStatusFailed.
  ///
  /// In de, this message translates to:
  /// **'Fehlgeschlagen'**
  String get paymentStatusFailed;

  /// No description provided for @paymentStatusFree.
  ///
  /// In de, this message translates to:
  /// **'Kostenlos'**
  String get paymentStatusFree;

  /// No description provided for @paymentStatusRefunded.
  ///
  /// In de, this message translates to:
  /// **'Erstattet'**
  String get paymentStatusRefunded;

  /// No description provided for @paymentStatusPartiallyRefunded.
  ///
  /// In de, this message translates to:
  /// **'Teilweise erstattet'**
  String get paymentStatusPartiallyRefunded;

  /// No description provided for @paymentStatusCancelled.
  ///
  /// In de, this message translates to:
  /// **'Abgebrochen'**
  String get paymentStatusCancelled;

  /// No description provided for @paymentStatusUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannt'**
  String get paymentStatusUnknown;

  /// No description provided for @bookingsLoading.
  ///
  /// In de, this message translates to:
  /// **'Buchungen werden geladen …'**
  String get bookingsLoading;

  /// No description provided for @bookingsEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen'**
  String get bookingsEmptyTitle;

  /// No description provided for @bookingsEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Buche einen Cube – deine Termine erscheinen dann hier.'**
  String get bookingsEmptyMessage;

  /// No description provided for @bookingsEmptyAction.
  ///
  /// In de, this message translates to:
  /// **'Cubes ansehen'**
  String get bookingsEmptyAction;

  /// No description provided for @bookingStudioDeleted.
  ///
  /// In de, this message translates to:
  /// **'Cube gelöscht'**
  String get bookingStudioDeleted;

  /// No description provided for @bookingStatusConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt'**
  String get bookingStatusConfirmed;

  /// No description provided for @bookingStatusPending.
  ///
  /// In de, this message translates to:
  /// **'Ausstehend'**
  String get bookingStatusPending;

  /// No description provided for @bookingStatusDone.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get bookingStatusDone;

  /// No description provided for @bookingStatusCancelled.
  ///
  /// In de, this message translates to:
  /// **'Storniert'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusFailed.
  ///
  /// In de, this message translates to:
  /// **'Fehlgeschlagen'**
  String get bookingStatusFailed;

  /// No description provided for @bookingTimeRange.
  ///
  /// In de, this message translates to:
  /// **'{start} – {end} Uhr'**
  String bookingTimeRange(String start, String end);

  /// No description provided for @bookingDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Buchung #{id}'**
  String bookingDetailTitle(int id);

  /// No description provided for @bookingDetailLoading.
  ///
  /// In de, this message translates to:
  /// **'Buchung wird geladen …'**
  String get bookingDetailLoading;

  /// No description provided for @bookingDetailDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get bookingDetailDate;

  /// No description provided for @bookingDetailTime.
  ///
  /// In de, this message translates to:
  /// **'Zeit'**
  String get bookingDetailTime;

  /// No description provided for @bookingDetailAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get bookingDetailAddress;

  /// No description provided for @bookingDetailCreatedAt.
  ///
  /// In de, this message translates to:
  /// **'Gebucht am'**
  String get bookingDetailCreatedAt;

  /// No description provided for @bookingDetailPaid.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get bookingDetailPaid;

  /// No description provided for @bookingAccessCode.
  ///
  /// In de, this message translates to:
  /// **'Zutrittscode'**
  String get bookingAccessCode;

  /// No description provided for @bookingAccessCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Gib diesen Code während deiner Buchung am Schloss des Cubes ein.'**
  String get bookingAccessCodeHint;

  /// No description provided for @bookingAccessCodeValidity.
  ///
  /// In de, this message translates to:
  /// **'Gültig von {from} bis {until}'**
  String bookingAccessCodeValidity(String from, String until);

  /// No description provided for @bookingAccessCodeCopy.
  ///
  /// In de, this message translates to:
  /// **'Code kopieren'**
  String get bookingAccessCodeCopy;

  /// No description provided for @bookingAccessCodeCopied.
  ///
  /// In de, this message translates to:
  /// **'Zutrittscode kopiert'**
  String get bookingAccessCodeCopied;

  /// No description provided for @bookingCancel.
  ///
  /// In de, this message translates to:
  /// **'Buchung stornieren'**
  String get bookingCancel;

  /// No description provided for @bookingCancelTitle.
  ///
  /// In de, this message translates to:
  /// **'Buchung stornieren?'**
  String get bookingCancelTitle;

  /// No description provided for @bookingCancelMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Buchung im {studio} am {date} wird storniert.'**
  String bookingCancelMessage(String studio, String date);

  /// No description provided for @bookingCancelRefund.
  ///
  /// In de, this message translates to:
  /// **'{percent} % der Zahlung werden automatisch erstattet.'**
  String bookingCancelRefund(int percent);

  /// No description provided for @bookingCancelConfirm.
  ///
  /// In de, this message translates to:
  /// **'Stornieren'**
  String get bookingCancelConfirm;

  /// No description provided for @bookingCancelKeep.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get bookingCancelKeep;

  /// No description provided for @bookingCancelPolicy.
  ///
  /// In de, this message translates to:
  /// **'Bis 48 Stunden vor Beginn wird alles erstattet, bis 24 Stunden vorher 50 %, danach nichts. Nach Beginn ist keine Stornierung mehr möglich.'**
  String get bookingCancelPolicy;

  /// No description provided for @calendarLoading.
  ///
  /// In de, this message translates to:
  /// **'Kalender wird geladen …'**
  String get calendarLoading;

  /// No description provided for @calendarMonthEmpty.
  ///
  /// In de, this message translates to:
  /// **'In diesem Monat gibt es keine geplanten oder abgeschlossenen Cube-Sessions.'**
  String get calendarMonthEmpty;

  /// No description provided for @calendarDayEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag gibt es keine geplanten oder abgeschlossenen Cube-Sessions.'**
  String get calendarDayEmpty;

  /// No description provided for @calendarShowMonth.
  ///
  /// In de, this message translates to:
  /// **'Ganzer Monat'**
  String get calendarShowMonth;

  /// No description provided for @calendarAllBookings.
  ///
  /// In de, this message translates to:
  /// **'Alle Buchungen'**
  String get calendarAllBookings;

  /// No description provided for @mapLoading.
  ///
  /// In de, this message translates to:
  /// **'Karte wird geladen …'**
  String get mapLoading;

  /// No description provided for @mapErrorTitle.
  ///
  /// In de, this message translates to:
  /// **'Cubes konnten nicht geladen werden'**
  String get mapErrorTitle;

  /// No description provided for @mapEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Cubes auf der Karte'**
  String get mapEmptyTitle;

  /// No description provided for @mapEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Sobald ein Cube einen Standort hat, erscheint er hier.'**
  String get mapEmptyMessage;

  /// No description provided for @settingsLegal.
  ///
  /// In de, this message translates to:
  /// **'Info & Rechtliches'**
  String get settingsLegal;

  /// No description provided for @legalImprint.
  ///
  /// In de, this message translates to:
  /// **'Impressum'**
  String get legalImprint;

  /// No description provided for @legalPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get legalPrivacy;

  /// No description provided for @legalTerms.
  ///
  /// In de, this message translates to:
  /// **'AGB'**
  String get legalTerms;

  /// No description provided for @profileTitle.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @profileGoogleHint.
  ///
  /// In de, this message translates to:
  /// **'Name und E-Mail kommen von deinem Google-Konto und können hier nicht geändert werden.'**
  String get profileGoogleHint;

  /// No description provided for @profileDelete.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get profileDelete;

  /// No description provided for @profileDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen?'**
  String get profileDeleteTitle;

  /// No description provided for @profileDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto und deine Daten werden endgültig gelöscht. Das kann nicht rückgängig gemacht werden. Offene Buchungen musst du vorher stornieren.'**
  String get profileDeleteMessage;

  /// No description provided for @profileDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get profileDeleteConfirm;

  /// No description provided for @profileDeleted.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto wurde gelöscht.'**
  String get profileDeleted;

  /// No description provided for @passwordChangeTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get passwordChangeTitle;

  /// No description provided for @passwordChangeIntro.
  ///
  /// In de, this message translates to:
  /// **'Wir schicken dir einen 6-stelligen Code an {email}. Damit legst du ein neues Passwort fest.'**
  String passwordChangeIntro(String email);

  /// No description provided for @passwordChangeSendCode.
  ///
  /// In de, this message translates to:
  /// **'Code senden'**
  String get passwordChangeSendCode;

  /// No description provided for @bookingsFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Cubes'**
  String get bookingsFilterAll;

  /// No description provided for @bookingsFilteredEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen in diesem Cube.'**
  String get bookingsFilteredEmpty;

  /// No description provided for @adminBookingsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen gefunden.'**
  String get adminBookingsEmpty;

  /// No description provided for @adminFilterAllUsers.
  ///
  /// In de, this message translates to:
  /// **'Alle Nutzer'**
  String get adminFilterAllUsers;

  /// No description provided for @adminFilterPickUser.
  ///
  /// In de, this message translates to:
  /// **'Nutzer auswählen'**
  String get adminFilterPickUser;

  /// No description provided for @adminFilterSearch.
  ///
  /// In de, this message translates to:
  /// **'Name suchen'**
  String get adminFilterSearch;

  /// No description provided for @adminFilterReset.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get adminFilterReset;

  /// No description provided for @bookingCustomer.
  ///
  /// In de, this message translates to:
  /// **'Kunde'**
  String get bookingCustomer;

  /// No description provided for @bookingCustomerId.
  ///
  /// In de, this message translates to:
  /// **'Kunden-ID'**
  String get bookingCustomerId;

  /// No description provided for @bookingCustomerName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get bookingCustomerName;

  /// No description provided for @bookingCustomerDeleted.
  ///
  /// In de, this message translates to:
  /// **'Konto gelöscht'**
  String get bookingCustomerDeleted;

  /// No description provided for @adminUsersLoading.
  ///
  /// In de, this message translates to:
  /// **'Nutzer werden geladen …'**
  String get adminUsersLoading;

  /// No description provided for @adminUsersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Nutzer gefunden.'**
  String get adminUsersEmpty;

  /// No description provided for @adminUserTitle.
  ///
  /// In de, this message translates to:
  /// **'Nutzer #{id}'**
  String adminUserTitle(int id);

  /// No description provided for @adminUserLoading.
  ///
  /// In de, this message translates to:
  /// **'Nutzer wird geladen …'**
  String get adminUserLoading;

  /// No description provided for @adminUserRoleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Administrator'**
  String get adminUserRoleAdmin;

  /// No description provided for @adminUserRoleHint.
  ///
  /// In de, this message translates to:
  /// **'Administratoren verwalten Cubes, Nutzer, Buchungen und Gutscheine.'**
  String get adminUserRoleHint;

  /// No description provided for @adminUserGoogle.
  ///
  /// In de, this message translates to:
  /// **'Google-Konto'**
  String get adminUserGoogle;

  /// No description provided for @adminUserSaved.
  ///
  /// In de, this message translates to:
  /// **'Nutzer gespeichert.'**
  String get adminUserSaved;

  /// No description provided for @adminUserSelf.
  ///
  /// In de, this message translates to:
  /// **'Das ist dein eigenes Konto. Rolle und Löschen sind hier gesperrt; deine Daten änderst du im Profil.'**
  String get adminUserSelf;

  /// No description provided for @adminUserOpenProfile.
  ///
  /// In de, this message translates to:
  /// **'Zum Profil'**
  String get adminUserOpenProfile;

  /// No description provided for @adminUserDelete.
  ///
  /// In de, this message translates to:
  /// **'Nutzer löschen'**
  String get adminUserDelete;

  /// No description provided for @adminUserDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Nutzer löschen?'**
  String get adminUserDeleteTitle;

  /// No description provided for @adminUserDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} und alle Daten des Kontos werden endgültig gelöscht. Offene Buchungen müssen vorher storniert werden.'**
  String adminUserDeleteMessage(String name);

  /// No description provided for @adminUserDeleted.
  ///
  /// In de, this message translates to:
  /// **'Nutzer gelöscht.'**
  String get adminUserDeleted;

  /// No description provided for @settingsVouchers.
  ///
  /// In de, this message translates to:
  /// **'Gutscheine'**
  String get settingsVouchers;

  /// No description provided for @settingsVouchersHint.
  ///
  /// In de, this message translates to:
  /// **'Anlegen und deaktivieren'**
  String get settingsVouchersHint;

  /// No description provided for @adminVouchersLoading.
  ///
  /// In de, this message translates to:
  /// **'Gutscheine werden geladen …'**
  String get adminVouchersLoading;

  /// No description provided for @adminVouchersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gutscheine.'**
  String get adminVouchersEmpty;

  /// No description provided for @adminVoucherNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Gutschein'**
  String get adminVoucherNew;

  /// No description provided for @adminVoucherActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get adminVoucherActive;

  /// No description provided for @adminVoucherInactive.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert'**
  String get adminVoucherInactive;

  /// No description provided for @adminVoucherExpired.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufen'**
  String get adminVoucherExpired;

  /// No description provided for @adminVoucherExpires.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis {date}'**
  String adminVoucherExpires(String date);

  /// No description provided for @adminVoucherLimits.
  ///
  /// In de, this message translates to:
  /// **'{perUser}× pro Person{total}'**
  String adminVoucherLimits(int perUser, String total);

  /// No description provided for @adminVoucherTotalLimit.
  ///
  /// In de, this message translates to:
  /// **', insgesamt {total}×'**
  String adminVoucherTotalLimit(int total);

  /// No description provided for @adminVoucherCardCheck.
  ///
  /// In de, this message translates to:
  /// **'Kartenprüfung'**
  String get adminVoucherCardCheck;

  /// No description provided for @adminVoucherDeactivate.
  ///
  /// In de, this message translates to:
  /// **'Deaktivieren'**
  String get adminVoucherDeactivate;

  /// No description provided for @adminVoucherDeactivateTitle.
  ///
  /// In de, this message translates to:
  /// **'Gutschein deaktivieren?'**
  String get adminVoucherDeactivateTitle;

  /// No description provided for @adminVoucherDeactivateMessage.
  ///
  /// In de, this message translates to:
  /// **'{code} kann danach nicht mehr eingelöst werden. Das lässt sich nicht rückgängig machen.'**
  String adminVoucherDeactivateMessage(String code);

  /// No description provided for @adminVoucherDeactivated.
  ///
  /// In de, this message translates to:
  /// **'Gutschein deaktiviert.'**
  String get adminVoucherDeactivated;

  /// No description provided for @voucherDiscountPercent.
  ///
  /// In de, this message translates to:
  /// **'{percent} % Rabatt'**
  String voucherDiscountPercent(int percent);

  /// No description provided for @voucherDiscountAmount.
  ///
  /// In de, this message translates to:
  /// **'{amount} Rabatt'**
  String voucherDiscountAmount(String amount);

  /// No description provided for @voucherDiscountHours.
  ///
  /// In de, this message translates to:
  /// **'{hours} Std. gratis'**
  String voucherDiscountHours(String hours);

  /// No description provided for @adminVoucherCode.
  ///
  /// In de, this message translates to:
  /// **'Code'**
  String get adminVoucherCode;

  /// No description provided for @adminVoucherCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Wird in Großbuchstaben gespeichert, z. B. SOMMER25'**
  String get adminVoucherCodeHint;

  /// No description provided for @adminVoucherName.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get adminVoucherName;

  /// No description provided for @adminVoucherNameHint.
  ///
  /// In de, this message translates to:
  /// **'Wird beim Buchen angezeigt'**
  String get adminVoucherNameHint;

  /// No description provided for @adminVoucherType.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get adminVoucherType;

  /// No description provided for @adminVoucherTypePercent.
  ///
  /// In de, this message translates to:
  /// **'Prozent'**
  String get adminVoucherTypePercent;

  /// No description provided for @adminVoucherTypeAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get adminVoucherTypeAmount;

  /// No description provided for @adminVoucherTypeHours.
  ///
  /// In de, this message translates to:
  /// **'Freistunden'**
  String get adminVoucherTypeHours;

  /// No description provided for @adminVoucherPercent.
  ///
  /// In de, this message translates to:
  /// **'Rabatt in %'**
  String get adminVoucherPercent;

  /// No description provided for @adminVoucherAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag in €'**
  String get adminVoucherAmount;

  /// No description provided for @adminVoucherHours.
  ///
  /// In de, this message translates to:
  /// **'Stunden'**
  String get adminVoucherHours;

  /// No description provided for @adminVoucherPerUser.
  ///
  /// In de, this message translates to:
  /// **'Einlösungen pro Person'**
  String get adminVoucherPerUser;

  /// No description provided for @adminVoucherTotal.
  ///
  /// In de, this message translates to:
  /// **'Einlösungen insgesamt (optional)'**
  String get adminVoucherTotal;

  /// No description provided for @adminVoucherExpiry.
  ///
  /// In de, this message translates to:
  /// **'Ablaufdatum'**
  String get adminVoucherExpiry;

  /// No description provided for @adminVoucherNoExpiry.
  ///
  /// In de, this message translates to:
  /// **'Kein Ablaufdatum'**
  String get adminVoucherNoExpiry;

  /// No description provided for @adminVoucherCardCheckHint.
  ///
  /// In de, this message translates to:
  /// **'Bei Gutscheinen, die die ganze Buchung decken: Karte prüfen (ohne Abbuchung) gegen Mehrfachnutzung.'**
  String get adminVoucherCardCheckHint;

  /// No description provided for @adminVoucherCreate.
  ///
  /// In de, this message translates to:
  /// **'Gutschein anlegen'**
  String get adminVoucherCreate;

  /// No description provided for @adminVoucherCreated.
  ///
  /// In de, this message translates to:
  /// **'Gutschein angelegt.'**
  String get adminVoucherCreated;

  /// No description provided for @validationVoucherCode.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Code ohne Leerzeichen eingeben.'**
  String get validationVoucherCode;

  /// No description provided for @validationVoucherName.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Bezeichnung eingeben.'**
  String get validationVoucherName;

  /// No description provided for @validationPercent.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl von 1 bis 100 eingeben.'**
  String get validationPercent;

  /// No description provided for @validationPositiveAmount.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Betrag über 0 eingeben.'**
  String get validationPositiveAmount;

  /// No description provided for @validationPositiveHours.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Stundenanzahl über 0 eingeben (Viertelstunden: 0,25).'**
  String get validationPositiveHours;

  /// No description provided for @validationPositiveCount.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine ganze Zahl ab 1 eingeben.'**
  String get validationPositiveCount;

  /// No description provided for @adminUserPayments.
  ///
  /// In de, this message translates to:
  /// **'Zahlungen ansehen'**
  String get adminUserPayments;

  /// No description provided for @adminUserPaymentsTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlungen von {name}'**
  String adminUserPaymentsTitle(String name);

  /// No description provided for @adminStudioNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Cube'**
  String get adminStudioNew;

  /// No description provided for @adminStudioTitle.
  ///
  /// In de, this message translates to:
  /// **'Cube bearbeiten'**
  String get adminStudioTitle;

  /// No description provided for @adminStudioLoading.
  ///
  /// In de, this message translates to:
  /// **'Cube wird geladen …'**
  String get adminStudioLoading;

  /// No description provided for @adminStudioSmartlock.
  ///
  /// In de, this message translates to:
  /// **'Smartlock-ID'**
  String get adminStudioSmartlock;

  /// No description provided for @adminStudioName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get adminStudioName;

  /// No description provided for @adminStudioDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get adminStudioDescription;

  /// No description provided for @adminStudioStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße'**
  String get adminStudioStreet;

  /// No description provided for @adminStudioPlz.
  ///
  /// In de, this message translates to:
  /// **'Postleitzahl'**
  String get adminStudioPlz;

  /// No description provided for @adminStudioCity.
  ///
  /// In de, this message translates to:
  /// **'Stadt'**
  String get adminStudioCity;

  /// No description provided for @adminStudioCountry.
  ///
  /// In de, this message translates to:
  /// **'Land'**
  String get adminStudioCountry;

  /// No description provided for @adminStudioRate.
  ///
  /// In de, this message translates to:
  /// **'Preis pro Stunde in €'**
  String get adminStudioRate;

  /// No description provided for @adminStudioAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get adminStudioAddress;

  /// No description provided for @adminStudioCoordinates.
  ///
  /// In de, this message translates to:
  /// **'Koordinaten: {lat}, {lon}'**
  String adminStudioCoordinates(String lat, String lon);

  /// No description provided for @adminStudioImages.
  ///
  /// In de, this message translates to:
  /// **'Bilder'**
  String get adminStudioImages;

  /// No description provided for @adminStudioImagesHint.
  ///
  /// In de, this message translates to:
  /// **'Genau {count} Bilder; das erste ist das Vorschaubild.'**
  String adminStudioImagesHint(int count);

  /// No description provided for @adminStudioImagesCount.
  ///
  /// In de, this message translates to:
  /// **'{current} von {count}'**
  String adminStudioImagesCount(int current, int count);

  /// No description provided for @adminStudioImagesAdd.
  ///
  /// In de, this message translates to:
  /// **'Bilder hinzufügen'**
  String get adminStudioImagesAdd;

  /// No description provided for @adminStudioImageRemove.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get adminStudioImageRemove;

  /// No description provided for @adminStudioImageLeft.
  ///
  /// In de, this message translates to:
  /// **'Nach vorne'**
  String get adminStudioImageLeft;

  /// No description provided for @adminStudioImagesMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte genau {count} Bilder auswählen.'**
  String adminStudioImagesMissing(int count);

  /// No description provided for @adminStudioImagesFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Bilder konnten nicht gelesen werden.'**
  String get adminStudioImagesFailed;

  /// No description provided for @adminStudioCreate.
  ///
  /// In de, this message translates to:
  /// **'Cube anlegen'**
  String get adminStudioCreate;

  /// No description provided for @adminStudioCreated.
  ///
  /// In de, this message translates to:
  /// **'Cube angelegt.'**
  String get adminStudioCreated;

  /// No description provided for @adminStudioSaved.
  ///
  /// In de, this message translates to:
  /// **'Cube gespeichert.'**
  String get adminStudioSaved;

  /// No description provided for @adminStudioInactive.
  ///
  /// In de, this message translates to:
  /// **'Inaktiv'**
  String get adminStudioInactive;

  /// No description provided for @adminStudioDelete.
  ///
  /// In de, this message translates to:
  /// **'Cube löschen'**
  String get adminStudioDelete;

  /// No description provided for @adminStudioDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Cube löschen?'**
  String get adminStudioDeleteTitle;

  /// No description provided for @adminStudioDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} wird endgültig gelöscht. Alle Buchungen dieses Cubes werden storniert, bezahlte erstattet und die Zugangscodes widerrufen.'**
  String adminStudioDeleteMessage(String name);

  /// No description provided for @adminStudioDeleted.
  ///
  /// In de, this message translates to:
  /// **'Cube gelöscht.'**
  String get adminStudioDeleted;

  /// No description provided for @validationRequiredField.
  ///
  /// In de, this message translates to:
  /// **'Bitte ausfüllen.'**
  String get validationRequiredField;

  /// No description provided for @validationMaxLength.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Zeichen.'**
  String validationMaxLength(int max);

  /// No description provided for @validationPlz.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Postleitzahl eingeben.'**
  String get validationPlz;

  /// No description provided for @validationWholeNumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine ganze Zahl eingeben.'**
  String get validationWholeNumber;

  /// No description provided for @adminRefund.
  ///
  /// In de, this message translates to:
  /// **'Erstatten'**
  String get adminRefund;

  /// No description provided for @adminRefundTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlung erstatten'**
  String get adminRefundTitle;

  /// No description provided for @adminRefundMessage.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt {paid}, bereits erstattet {refunded}. Welcher Anteil des bezahlten Betrags soll zurück?'**
  String adminRefundMessage(String paid, String refunded);

  /// No description provided for @adminRefundAmount.
  ///
  /// In de, this message translates to:
  /// **'Erstattet werden {amount}.'**
  String adminRefundAmount(String amount);

  /// No description provided for @adminRefundHint.
  ///
  /// In de, this message translates to:
  /// **'Die Buchung bleibt bestehen. Für Storno mit Erstattung „Buchung stornieren“ verwenden.'**
  String get adminRefundHint;

  /// No description provided for @adminRefundDone.
  ///
  /// In de, this message translates to:
  /// **'Erstattung veranlasst.'**
  String get adminRefundDone;

  /// No description provided for @adminStudioActive.
  ///
  /// In de, this message translates to:
  /// **'Buchbar'**
  String get adminStudioActive;

  /// No description provided for @adminStudioActiveHint.
  ///
  /// In de, this message translates to:
  /// **'Aus: Der Cube ist für Kund:innen ausgeblendet und kann nicht gebucht werden. Bestehende Buchungen bleiben.'**
  String get adminStudioActiveHint;

  /// No description provided for @adminStudioPosition.
  ///
  /// In de, this message translates to:
  /// **'Position auf der Karte'**
  String get adminStudioPosition;

  /// No description provided for @adminStudioPositionHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf die Karte, um den Pin zu setzen.'**
  String get adminStudioPositionHint;

  /// No description provided for @adminStudioPositionAuto.
  ///
  /// In de, this message translates to:
  /// **'Ohne gesetzten Pin wird die Position aus der Adresse bestimmt.'**
  String get adminStudioPositionAuto;

  /// No description provided for @adminStudioPositionAutoEdit.
  ///
  /// In de, this message translates to:
  /// **'Ohne verschobenen Pin bleibt die Position; bei geänderter Adresse wird sie neu bestimmt.'**
  String get adminStudioPositionAutoEdit;

  /// No description provided for @adminStudioPositionManual.
  ///
  /// In de, this message translates to:
  /// **'Pin von Hand gesetzt.'**
  String get adminStudioPositionManual;

  /// No description provided for @adminStudioPositionReset.
  ///
  /// In de, this message translates to:
  /// **'Aus Adresse bestimmen'**
  String get adminStudioPositionReset;

  /// No description provided for @visitCheckInOpensAt.
  ///
  /// In de, this message translates to:
  /// **'Einchecken ab {time} Uhr'**
  String visitCheckInOpensAt(String time);

  /// No description provided for @visitCodeAfterCheckIn.
  ///
  /// In de, this message translates to:
  /// **'Den Zutrittscode bekommst du eine Stunde vor Beginn, hier und per E-Mail. Sobald du ihn an der Tür eingibst, checkst du ein.'**
  String get visitCodeAfterCheckIn;

  /// No description provided for @visitCheckInTitle.
  ///
  /// In de, this message translates to:
  /// **'Einchecken'**
  String get visitCheckInTitle;

  /// No description provided for @visitCheckInHint.
  ///
  /// In de, this message translates to:
  /// **'Sag uns kurz, ob im Cube alles in Ordnung ist.'**
  String get visitCheckInHint;

  /// No description provided for @visitCheckIn.
  ///
  /// In de, this message translates to:
  /// **'Einchecken'**
  String get visitCheckIn;

  /// No description provided for @visitCheckOutTitle.
  ///
  /// In de, this message translates to:
  /// **'Auschecken'**
  String get visitCheckOutTitle;

  /// No description provided for @visitCheckOutHint.
  ///
  /// In de, this message translates to:
  /// **'Fertig? Checke aus und sag uns, ob du den Cube in Ordnung hinterlässt.'**
  String get visitCheckOutHint;

  /// No description provided for @visitCheckOut.
  ///
  /// In de, this message translates to:
  /// **'Auschecken'**
  String get visitCheckOut;

  /// No description provided for @visitCheckedInAt.
  ///
  /// In de, this message translates to:
  /// **'Eingecheckt um {time} Uhr'**
  String visitCheckedInAt(String time);

  /// No description provided for @visitCheckedOutAt.
  ///
  /// In de, this message translates to:
  /// **'Ausgecheckt um {time} Uhr'**
  String visitCheckedOutAt(String time);

  /// No description provided for @visitNotCheckedIn.
  ///
  /// In de, this message translates to:
  /// **'Nicht eingecheckt'**
  String get visitNotCheckedIn;

  /// No description provided for @visitDetailCheckedIn.
  ///
  /// In de, this message translates to:
  /// **'Eingecheckt'**
  String get visitDetailCheckedIn;

  /// No description provided for @visitDetailCheckedOut.
  ///
  /// In de, this message translates to:
  /// **'Ausgecheckt'**
  String get visitDetailCheckedOut;

  /// No description provided for @visitReportQuestion.
  ///
  /// In de, this message translates to:
  /// **'Ist im Cube alles in Ordnung?'**
  String get visitReportQuestion;

  /// No description provided for @visitFine.
  ///
  /// In de, this message translates to:
  /// **'Alles in Ordnung'**
  String get visitFine;

  /// No description provided for @visitFineHint.
  ///
  /// In de, this message translates to:
  /// **'Sauber, nichts kaputt, alles da.'**
  String get visitFineHint;

  /// No description provided for @visitProblem.
  ///
  /// In de, this message translates to:
  /// **'Problem melden'**
  String get visitProblem;

  /// No description provided for @visitProblemHint.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist kaputt, schmutzig oder fehlt.'**
  String get visitProblemHint;

  /// No description provided for @visitDescription.
  ///
  /// In de, this message translates to:
  /// **'Was ist los?'**
  String get visitDescription;

  /// No description provided for @visitDescriptionHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Die Lampe über dem Spiegel geht nicht.'**
  String get visitDescriptionHint;

  /// No description provided for @visitDescriptionRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte beschreibe das Problem.'**
  String get visitDescriptionRequired;

  /// No description provided for @visitPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos ({count} von {max})'**
  String visitPhotos(int count, int max);

  /// No description provided for @visitPhotosHint.
  ///
  /// In de, this message translates to:
  /// **'Fotos helfen uns, das Problem schnell zu beheben.'**
  String get visitPhotosHint;

  /// No description provided for @visitAddPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto hinzufügen'**
  String get visitAddPhoto;

  /// No description provided for @visitTakePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get visitTakePhoto;

  /// No description provided for @visitChoosePhoto.
  ///
  /// In de, this message translates to:
  /// **'Aus der Mediathek'**
  String get visitChoosePhoto;

  /// No description provided for @visitRemovePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto {index} entfernen'**
  String visitRemovePhoto(int index);

  /// No description provided for @visitChooseCondition.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle aus, ob alles in Ordnung ist.'**
  String get visitChooseCondition;

  /// No description provided for @settingsIncidents.
  ///
  /// In de, this message translates to:
  /// **'Meldungen'**
  String get settingsIncidents;

  /// No description provided for @settingsIncidentsHint.
  ///
  /// In de, this message translates to:
  /// **'Probleme, die Kund:innen beim Ein- und Auschecken melden'**
  String get settingsIncidentsHint;

  /// No description provided for @settingsIncidentsOpen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine offenen Meldungen} =1{1 offene Meldung} other{{count} offene Meldungen}}'**
  String settingsIncidentsOpen(int count);

  /// No description provided for @incidentsLoading.
  ///
  /// In de, this message translates to:
  /// **'Meldungen werden geladen …'**
  String get incidentsLoading;

  /// No description provided for @incidentsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Meldungen.'**
  String get incidentsEmpty;

  /// No description provided for @incidentsFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get incidentsFilterAll;

  /// No description provided for @incidentStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get incidentStatusOpen;

  /// No description provided for @incidentStatusInProgress.
  ///
  /// In de, this message translates to:
  /// **'In Bearbeitung'**
  String get incidentStatusInProgress;

  /// No description provided for @incidentStatusResolved.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get incidentStatusResolved;

  /// No description provided for @incidentTitle.
  ///
  /// In de, this message translates to:
  /// **'Meldung #{id}'**
  String incidentTitle(int id);

  /// No description provided for @incidentAtCheckIn.
  ///
  /// In de, this message translates to:
  /// **'Beim Einchecken'**
  String get incidentAtCheckIn;

  /// No description provided for @incidentAtCheckOut.
  ///
  /// In de, this message translates to:
  /// **'Beim Auschecken'**
  String get incidentAtCheckOut;

  /// No description provided for @incidentPhotoCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Fotos} =1{1 Foto} other{{count} Fotos}}'**
  String incidentPhotoCount(int count);

  /// No description provided for @incidentPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto {index}'**
  String incidentPhoto(int index);

  /// No description provided for @incidentReportedAt.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet am'**
  String get incidentReportedAt;

  /// No description provided for @incidentResolvedAt.
  ///
  /// In de, this message translates to:
  /// **'Erledigt am'**
  String get incidentResolvedAt;

  /// No description provided for @incidentCustomer.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet von'**
  String get incidentCustomer;

  /// No description provided for @incidentBooking.
  ///
  /// In de, this message translates to:
  /// **'Buchung'**
  String get incidentBooking;

  /// No description provided for @incidentPrevious.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Buchung im Cube'**
  String get incidentPrevious;

  /// No description provided for @incidentPreviousHint.
  ///
  /// In de, this message translates to:
  /// **'Wer den Cube zuletzt benutzt hat.'**
  String get incidentPreviousHint;

  /// No description provided for @incidentPreviousNone.
  ///
  /// In de, this message translates to:
  /// **'Keine vorherige Buchung.'**
  String get incidentPreviousNone;

  /// No description provided for @incidentPreviousCheckedOut.
  ///
  /// In de, this message translates to:
  /// **'Ausgecheckt um {time} Uhr'**
  String incidentPreviousCheckedOut(String time);

  /// No description provided for @incidentPreviousNotCheckedOut.
  ///
  /// In de, this message translates to:
  /// **'Nicht ausgecheckt'**
  String get incidentPreviousNotCheckedOut;

  /// No description provided for @incidentHandling.
  ///
  /// In de, this message translates to:
  /// **'Bearbeitung'**
  String get incidentHandling;

  /// No description provided for @incidentStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get incidentStatus;

  /// No description provided for @incidentNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz (intern)'**
  String get incidentNote;

  /// No description provided for @incidentSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get incidentSave;

  /// No description provided for @incidentSaved.
  ///
  /// In de, this message translates to:
  /// **'Meldung gespeichert'**
  String get incidentSaved;

  /// No description provided for @incidentOpenBooking.
  ///
  /// In de, this message translates to:
  /// **'Buchung öffnen'**
  String get incidentOpenBooking;

  /// No description provided for @reminderStartTitle.
  ///
  /// In de, this message translates to:
  /// **'🎶 Gleich geht\'s los'**
  String get reminderStartTitle;

  /// No description provided for @reminderStartBody.
  ///
  /// In de, this message translates to:
  /// **'Deine Session im {studio} beginnt um {start} Uhr. Gib deinen Code an der Tür ein und checke ein. Viel Spaß beim Spielen!'**
  String reminderStartBody(String studio, String start);

  /// No description provided for @reminderEndTitle.
  ///
  /// In de, this message translates to:
  /// **'{minutes, plural, =1{Noch 1 Minute} other{Noch {minutes} Minuten}}'**
  String reminderEndTitle(int minutes);

  /// No description provided for @reminderEndBody.
  ///
  /// In de, this message translates to:
  /// **'Deine Session im {studio} endet um {end} Uhr. Zeit für den letzten Take, dann bitte auschecken. 🎤'**
  String reminderEndBody(String studio, String end);

  /// No description provided for @reminderStudioFallback.
  ///
  /// In de, this message translates to:
  /// **'Cube'**
  String get reminderStudioFallback;

  /// No description provided for @reminderChannelName.
  ///
  /// In de, this message translates to:
  /// **'Buchungserinnerungen'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In de, this message translates to:
  /// **'Vor Beginn und vor Ende deiner Buchungen'**
  String get reminderChannelDescription;

  /// No description provided for @settingsReminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersHint.
  ///
  /// In de, this message translates to:
  /// **'{start} Min. vor Beginn und {end} Min. vor Ende deiner Buchungen'**
  String settingsRemindersHint(int start, String end);

  /// No description provided for @settingsRemindersDenied.
  ///
  /// In de, this message translates to:
  /// **'Mitteilungen sind für bcube ausgeschaltet. Erlaube sie in den Systemeinstellungen.'**
  String get settingsRemindersDenied;

  /// No description provided for @registerReadPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz lesen'**
  String get registerReadPrivacy;

  /// No description provided for @registerConfirmAdult.
  ///
  /// In de, this message translates to:
  /// **'Ich bin mindestens 18 Jahre alt.'**
  String get registerConfirmAdult;

  /// No description provided for @registerAdultRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte bestätige, dass du mindestens 18 Jahre alt bist.'**
  String get registerAdultRequired;

  /// No description provided for @termsUpdateTitle.
  ///
  /// In de, this message translates to:
  /// **'Nutzungsbedingungen'**
  String get termsUpdateTitle;

  /// No description provided for @termsUpdateSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte stimme unseren aktuellen AGB und der Datenschutzerklärung zu, um bcube weiter zu nutzen.'**
  String get termsUpdateSubtitle;

  /// No description provided for @termsUpdateAccept.
  ///
  /// In de, this message translates to:
  /// **'Zustimmen'**
  String get termsUpdateAccept;

  /// No description provided for @studioCapacity.
  ///
  /// In de, this message translates to:
  /// **'Bis {count} Personen'**
  String studioCapacity(int count);

  /// No description provided for @studioSize.
  ///
  /// In de, this message translates to:
  /// **'{sqm} m²'**
  String studioSize(int sqm);

  /// No description provided for @studioEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausstattung'**
  String get studioEquipment;

  /// No description provided for @studioHouseRules.
  ///
  /// In de, this message translates to:
  /// **'Hausregeln'**
  String get studioHouseRules;

  /// No description provided for @studioAccessAdmin.
  ///
  /// In de, this message translates to:
  /// **'Zugang'**
  String get studioAccessAdmin;

  /// No description provided for @studioAccessAdminHint.
  ///
  /// In de, this message translates to:
  /// **'Nur für Admins sichtbar. Kund:innen sehen den Zugang bei einer bestätigten Buchung.'**
  String get studioAccessAdminHint;

  /// No description provided for @bookingAccessInstructions.
  ///
  /// In de, this message translates to:
  /// **'So kommst du hinein'**
  String get bookingAccessInstructions;

  /// No description provided for @adminStudioRoom.
  ///
  /// In de, this message translates to:
  /// **'Raum & Ausstattung'**
  String get adminStudioRoom;

  /// No description provided for @adminStudioCapacity.
  ///
  /// In de, this message translates to:
  /// **'Personen (max.)'**
  String get adminStudioCapacity;

  /// No description provided for @adminStudioSize.
  ///
  /// In de, this message translates to:
  /// **'Größe in m²'**
  String get adminStudioSize;

  /// No description provided for @adminStudioEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausstattung'**
  String get adminStudioEquipment;

  /// No description provided for @adminStudioEquipmentHint.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Einträge, in der angezeigten Reihenfolge.'**
  String adminStudioEquipmentHint(int max);

  /// No description provided for @adminStudioEquipmentCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get adminStudioEquipmentCategory;

  /// No description provided for @adminStudioEquipmentName.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get adminStudioEquipmentName;

  /// No description provided for @adminStudioEquipmentUp.
  ///
  /// In de, this message translates to:
  /// **'Nach oben'**
  String get adminStudioEquipmentUp;

  /// No description provided for @adminStudioEquipmentRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get adminStudioEquipmentRemove;

  /// No description provided for @adminStudioEquipmentAdd.
  ///
  /// In de, this message translates to:
  /// **'Eintrag hinzufügen'**
  String get adminStudioEquipmentAdd;

  /// No description provided for @adminStudioHouseRules.
  ///
  /// In de, this message translates to:
  /// **'Hausregeln (optional)'**
  String get adminStudioHouseRules;

  /// No description provided for @adminStudioAccessInstructions.
  ///
  /// In de, this message translates to:
  /// **'Zugang (optional)'**
  String get adminStudioAccessInstructions;

  /// No description provided for @adminStudioAccessInstructionsHint.
  ///
  /// In de, this message translates to:
  /// **'Eingang, Stockwerk, Schlüsselbox: sehen Kund:innen erst bei einer bestätigten Buchung.'**
  String get adminStudioAccessInstructionsHint;

  /// No description provided for @validationNumberRange.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl von {min} bis {max} eingeben.'**
  String validationNumberRange(int min, int max);

  /// No description provided for @settingsPaymentMethods.
  ///
  /// In de, this message translates to:
  /// **'Zahlungsmethoden'**
  String get settingsPaymentMethods;

  /// No description provided for @settingsPaymentMethodsHint.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Karten ansehen und entfernen'**
  String get settingsPaymentMethodsHint;

  /// No description provided for @settingsLocks.
  ///
  /// In de, this message translates to:
  /// **'Schlösser'**
  String get settingsLocks;

  /// No description provided for @settingsLocksHint.
  ///
  /// In de, this message translates to:
  /// **'Status, Batterie und Codes der Nuki-Schlösser'**
  String get settingsLocksHint;

  /// No description provided for @settingsAudit.
  ///
  /// In de, this message translates to:
  /// **'Protokoll'**
  String get settingsAudit;

  /// No description provided for @settingsAuditHint.
  ///
  /// In de, this message translates to:
  /// **'Was Admins geändert haben'**
  String get settingsAuditHint;

  /// No description provided for @settingsEmailReminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung per E-Mail'**
  String get settingsEmailReminders;

  /// No description provided for @settingsEmailRemindersHint.
  ///
  /// In de, this message translates to:
  /// **'Eine E-Mail am Tag vor deiner Buchung, wenn du früher gebucht hast.'**
  String get settingsEmailRemindersHint;

  /// No description provided for @paymentMethodsLoading.
  ///
  /// In de, this message translates to:
  /// **'Karten werden geladen…'**
  String get paymentMethodsLoading;

  /// No description provided for @paymentMethodsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine gespeicherten Karten. Beim Bezahlen kannst du eine Karte für das nächste Mal speichern.'**
  String get paymentMethodsEmpty;

  /// No description provided for @paymentMethodsValidUntil.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis {expiry}'**
  String paymentMethodsValidUntil(String expiry);

  /// No description provided for @paymentMethodsHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Karten speichert unser Zahlungsdienstleister Stripe, nicht bcube.'**
  String get paymentMethodsHint;

  /// No description provided for @paymentMethodsRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get paymentMethodsRemove;

  /// No description provided for @paymentMethodsRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'Karte entfernen'**
  String get paymentMethodsRemoveTitle;

  /// No description provided for @paymentMethodsRemoveMessage.
  ///
  /// In de, this message translates to:
  /// **'{card} wird aus deinem Konto entfernt. Du kannst sie bei der nächsten Zahlung wieder speichern.'**
  String paymentMethodsRemoveMessage(String card);

  /// No description provided for @locksLoading.
  ///
  /// In de, this message translates to:
  /// **'Schlösser werden geladen…'**
  String get locksLoading;

  /// No description provided for @locksMockMode.
  ///
  /// In de, this message translates to:
  /// **'Nuki-Testmodus aktiv: Es werden keine echten Codes gesendet, Status und Batterie sind unbekannt. Vor dem Start abschalten (NUKI_MOCK_ENABLED=false).'**
  String get locksMockMode;

  /// No description provided for @locksNukiUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Nuki ist gerade nicht erreichbar. Angezeigt werden nur unsere eigenen Daten.'**
  String get locksNukiUnreachable;

  /// No description provided for @locksEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Schlösser.'**
  String get locksEmpty;

  /// No description provided for @locksUnknown.
  ///
  /// In de, this message translates to:
  /// **'Nuki kennt dieses Schloss nicht – Smartlock-ID im Cube prüfen'**
  String get locksUnknown;

  /// No description provided for @locksOffline.
  ///
  /// In de, this message translates to:
  /// **'Offline – neue Codes erreichen das Schloss nicht'**
  String get locksOffline;

  /// No description provided for @locksBatteryLow.
  ///
  /// In de, this message translates to:
  /// **'Batterie fast leer'**
  String get locksBatteryLow;

  /// No description provided for @locksFailedRemovals.
  ///
  /// In de, this message translates to:
  /// **'{count} Code(s) ließen sich nicht entfernen – in der Nuki-App prüfen'**
  String locksFailedRemovals(int count);

  /// No description provided for @locksNoCube.
  ///
  /// In de, this message translates to:
  /// **'Keinem Cube zugeordnet'**
  String get locksNoCube;

  /// No description provided for @locksOpenRemotely.
  ///
  /// In de, this message translates to:
  /// **'Tür aus der Ferne öffnen'**
  String get locksOpenRemotely;

  /// No description provided for @locksOpenTitle.
  ///
  /// In de, this message translates to:
  /// **'Tür jetzt öffnen?'**
  String get locksOpenTitle;

  /// No description provided for @locksOpenReason.
  ///
  /// In de, this message translates to:
  /// **'Warum? (steht im Protokoll)'**
  String get locksOpenReason;

  /// No description provided for @locksOpenReasonHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Code geht nicht, Buchung #42'**
  String get locksOpenReasonHint;

  /// No description provided for @locksOpenNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt öffnen'**
  String get locksOpenNow;

  /// No description provided for @locksOnline.
  ///
  /// In de, this message translates to:
  /// **'Online'**
  String get locksOnline;

  /// No description provided for @locksOfflineShort.
  ///
  /// In de, this message translates to:
  /// **'Offline'**
  String get locksOfflineShort;

  /// No description provided for @locksBattery.
  ///
  /// In de, this message translates to:
  /// **'Batterie {percent} %'**
  String locksBattery(int percent);

  /// No description provided for @locksBatteryCritical.
  ///
  /// In de, this message translates to:
  /// **'Batterie kritisch'**
  String get locksBatteryCritical;

  /// No description provided for @locksBatteryOk.
  ///
  /// In de, this message translates to:
  /// **'Batterie ok'**
  String get locksBatteryOk;

  /// No description provided for @locksDoorOpen.
  ///
  /// In de, this message translates to:
  /// **'Tür offen'**
  String get locksDoorOpen;

  /// No description provided for @locksDoorClosed.
  ///
  /// In de, this message translates to:
  /// **'Tür zu'**
  String get locksDoorClosed;

  /// No description provided for @locksActiveCodes.
  ///
  /// In de, this message translates to:
  /// **'{count} aktive Codes'**
  String locksActiveCodes(int count);

  /// No description provided for @locksPendingRemovals.
  ///
  /// In de, this message translates to:
  /// **'{count} werden entfernt'**
  String locksPendingRemovals(int count);

  /// No description provided for @locksFallbackName.
  ///
  /// In de, this message translates to:
  /// **'Schloss {id}'**
  String locksFallbackName(int id);

  /// No description provided for @locksCubeInactive.
  ///
  /// In de, this message translates to:
  /// **'nicht buchbar'**
  String get locksCubeInactive;

  /// No description provided for @auditLoading.
  ///
  /// In de, this message translates to:
  /// **'Protokoll wird geladen…'**
  String get auditLoading;

  /// No description provided for @auditEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge.'**
  String get auditEmpty;

  /// No description provided for @auditDeletedActor.
  ///
  /// In de, this message translates to:
  /// **'Konto #{id} (gelöscht)'**
  String auditDeletedActor(int id);

  /// No description provided for @auditSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get auditSystem;

  /// No description provided for @settingsNotifications.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen'**
  String get settingsNotifications;

  /// No description provided for @settingsNotificationsHint.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen vor deinen Buchungen'**
  String get settingsNotificationsHint;

  /// No description provided for @notificationsInfo.
  ///
  /// In de, this message translates to:
  /// **'Buchungsbestätigungen, Türcodes, Rechnungen und Stornierungen bekommst du immer per E-Mail.'**
  String get notificationsInfo;

  /// No description provided for @settingsSectionAdmin.
  ///
  /// In de, this message translates to:
  /// **'Verwaltung'**
  String get settingsSectionAdmin;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.'**
  String get logoutConfirmMessage;

  /// No description provided for @profileAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get profileAddress;

  /// No description provided for @addressStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße und Hausnummer'**
  String get addressStreet;

  /// No description provided for @addressPlz.
  ///
  /// In de, this message translates to:
  /// **'PLZ'**
  String get addressPlz;

  /// No description provided for @addressCity.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get addressCity;

  /// No description provided for @addressCountry.
  ///
  /// In de, this message translates to:
  /// **'Land'**
  String get addressCountry;

  /// No description provided for @validationStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße und Hausnummer sind erforderlich.'**
  String get validationStreet;

  /// No description provided for @validationPlzRequired.
  ///
  /// In de, this message translates to:
  /// **'PLZ ist erforderlich.'**
  String get validationPlzRequired;

  /// No description provided for @validationCity.
  ///
  /// In de, this message translates to:
  /// **'Ort ist erforderlich.'**
  String get validationCity;

  /// No description provided for @validationCountry.
  ///
  /// In de, this message translates to:
  /// **'Land ist erforderlich.'**
  String get validationCountry;

  /// No description provided for @studioEquipmentCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Gerät} other{{count} Geräte}}'**
  String studioEquipmentCount(int count);

  /// No description provided for @settingsPersonal.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Daten'**
  String get settingsPersonal;

  /// No description provided for @settingsAddressMissing.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Adresse hinterlegt'**
  String get settingsAddressMissing;

  /// No description provided for @settingsPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort mit Code per E-Mail'**
  String get settingsPasswordHint;

  /// No description provided for @profileAddressHint.
  ///
  /// In de, this message translates to:
  /// **'Steht auf deinen Rechnungen.'**
  String get profileAddressHint;

  /// No description provided for @logoutDone.
  ///
  /// In de, this message translates to:
  /// **'Erfolgreich abgemeldet.'**
  String get logoutDone;

  /// No description provided for @settingsLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'Systemsprache'**
  String get languageSystem;

  /// No description provided for @languageGerman.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// No description provided for @languageEnglish.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @loginWithApple.
  ///
  /// In de, this message translates to:
  /// **'Mit Apple anmelden'**
  String get loginWithApple;

  /// No description provided for @appleErrorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung mit Apple ist fehlgeschlagen.'**
  String get appleErrorGeneric;

  /// No description provided for @profileAppleHint.
  ///
  /// In de, this message translates to:
  /// **'Vorname, Nachname und E-Mail stammen von deiner Apple-ID und können hier nicht geändert werden.'**
  String get profileAppleHint;

  /// No description provided for @adminUserApple.
  ///
  /// In de, this message translates to:
  /// **'Apple'**
  String get adminUserApple;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In de, this message translates to:
  /// **'E-Mail-Adresse bestätigen'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wir haben einen 6-stelligen Code an {email} geschickt. Gib ihn hier ein, um die Adresse zu bestätigen.'**
  String verifyEmailSubtitle(String email);

  /// No description provided for @verifyEmailConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get verifyEmailConfirm;

  /// No description provided for @verifyEmailBackToLogin.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Anmeldung'**
  String get verifyEmailBackToLogin;

  /// No description provided for @verifyEmailChangeTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue E-Mail-Adresse bestätigen'**
  String get verifyEmailChangeTitle;

  /// No description provided for @verifyEmailChangeDone.
  ///
  /// In de, this message translates to:
  /// **'Deine neue E-Mail-Adresse ist bestätigt.'**
  String get verifyEmailChangeDone;

  /// No description provided for @verifyEmailSpamHint.
  ///
  /// In de, this message translates to:
  /// **'Keine Mail bekommen? Schau im Spam-Ordner nach. Der Code gilt 15 Minuten.'**
  String get verifyEmailSpamHint;

  /// No description provided for @verifyEmailDone.
  ///
  /// In de, this message translates to:
  /// **'Deine E-Mail-Adresse ist bestätigt. Willkommen bei bcube!'**
  String get verifyEmailDone;

  /// No description provided for @myCubeTitle.
  ///
  /// In de, this message translates to:
  /// **'Mein Cube'**
  String get myCubeTitle;

  /// No description provided for @myCubeSettingsHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Licht im Cube: Helligkeit, Farbe, Szene.'**
  String get myCubeSettingsHint;

  /// No description provided for @myCubeSaved.
  ///
  /// In de, this message translates to:
  /// **'Dein Lichtprofil ist gespeichert, in der App und im Web.'**
  String get myCubeSaved;

  /// No description provided for @myCubePreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau des Lichts'**
  String get myCubePreview;

  /// No description provided for @myCubeOff.
  ///
  /// In de, this message translates to:
  /// **'Licht aus'**
  String get myCubeOff;

  /// No description provided for @myCubeBrightness.
  ///
  /// In de, this message translates to:
  /// **'Helligkeit {percent} %'**
  String myCubeBrightness(int percent);

  /// No description provided for @myCubeNote.
  ///
  /// In de, this message translates to:
  /// **'Noch ist kein Studio angebunden: Dein Profil ist gespeichert und wird später beim Betreten angewendet.'**
  String get myCubeNote;

  /// No description provided for @myCubeModeWhite.
  ///
  /// In de, this message translates to:
  /// **'Weiß'**
  String get myCubeModeWhite;

  /// No description provided for @myCubeModeColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get myCubeModeColor;

  /// No description provided for @myCubeModeScene.
  ///
  /// In de, this message translates to:
  /// **'Szene'**
  String get myCubeModeScene;

  /// No description provided for @myCubeColorTem.
  ///
  /// In de, this message translates to:
  /// **'Farbtemperatur {kelvin} K'**
  String myCubeColorTem(int kelvin);

  /// No description provided for @myCubeSceneSunset.
  ///
  /// In de, this message translates to:
  /// **'Sonnenuntergang'**
  String get myCubeSceneSunset;

  /// No description provided for @myCubeSceneOcean.
  ///
  /// In de, this message translates to:
  /// **'Ozean'**
  String get myCubeSceneOcean;

  /// No description provided for @myCubeSceneForest.
  ///
  /// In de, this message translates to:
  /// **'Wald'**
  String get myCubeSceneForest;

  /// No description provided for @myCubeSceneCampfire.
  ///
  /// In de, this message translates to:
  /// **'Lagerfeuer'**
  String get myCubeSceneCampfire;

  /// No description provided for @myCubeSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get myCubeSave;

  /// No description provided for @offlineCheckInSaved.
  ///
  /// In de, this message translates to:
  /// **'Eingecheckt, auch ohne Netz. Dein Code ist da; der Bericht geht raus, sobald du wieder Empfang hast. Viel Spaß! 🎶'**
  String get offlineCheckInSaved;

  /// No description provided for @offlineCheckOutSaved.
  ///
  /// In de, this message translates to:
  /// **'Ausgecheckt, auch ohne Netz. Wir senden es, sobald du wieder Empfang hast. Danke und bis bald! 🎵'**
  String get offlineCheckOutSaved;

  /// No description provided for @offlinePendingNote.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gesendet: Das holen wir automatisch nach, sobald du wieder Netz hast.'**
  String get offlinePendingNote;

  /// No description provided for @offlinePassTitle.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz? Kein Problem.'**
  String get offlinePassTitle;

  /// No description provided for @offlinePassHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Buchung ist auf dem Handy gespeichert. Einchecken und den Türcode sehen geht auch offline.'**
  String get offlinePassHint;

  /// No description provided for @offlineTodayBanner.
  ///
  /// In de, this message translates to:
  /// **'{studio}, {time}: dein Zutritt ist auf dem Handy, auch ohne Netz.'**
  String offlineTodayBanner(String studio, String time);

  /// No description provided for @settingsAbout.
  ///
  /// In de, this message translates to:
  /// **'Über bcube'**
  String get settingsAbout;

  /// No description provided for @accessCodePendingTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Türcode wird gerade erstellt'**
  String get accessCodePendingTitle;

  /// No description provided for @accessCodePendingBody.
  ///
  /// In de, this message translates to:
  /// **'Das Türschloss war kurz nicht erreichbar. Wir versuchen es automatisch weiter und unser Team ist informiert. Zieh die Seite in ein paar Minuten nach unten, um sie neu zu laden. Kommst du vor Ort nicht hinein, ruf die Nummer am Schild an der Tür an.'**
  String get accessCodePendingBody;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
