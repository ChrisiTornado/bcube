// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get bookingStatusInSession => 'In Session';

  @override
  String get visitEnterCodeFirst => 'Gib deinen Zutrittscode an der Tür ein, dann kannst du einchecken.';

  @override
  String get adminUserData => 'Kontodaten';

  @override
  String get adminUserEmailVerified => 'E-Mail bestätigt';

  @override
  String get adminUserYes => 'Ja';

  @override
  String get adminUserNo => 'Nein';

  @override
  String get adminUserSignIn => 'Anmeldung mit';

  @override
  String get adminUserLanguage => 'Sprache';

  @override
  String get adminUserBookings => 'Buchungen';

  @override
  String get adminUserNoBookings => 'Noch keine Buchungen.';

  @override
  String get appTitle => 'bcube';

  @override
  String get tabStudios => 'Cubes';

  @override
  String get tabMap => 'Karte';

  @override
  String get tabBookings => 'Buchungen';

  @override
  String get tabCalendar => 'Kalender';

  @override
  String get tabSettings => 'Einstellungen';

  @override
  String get tabAdminStudios => 'Studios';

  @override
  String get tabUsers => 'Nutzer';

  @override
  String get loadingSession => 'Sitzung wird geladen …';

  @override
  String get loading => 'Wird geladen …';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get errorTitle => 'Etwas ist schiefgelaufen';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get loginSubtitle => 'Melde dich mit deinem bcube-Konto an.';

  @override
  String get emailLabel => 'E-Mail';

  @override
  String get passwordLabel => 'Passwort';

  @override
  String get loginButton => 'Anmelden';

  @override
  String get loginBrowseAsGuest => 'Ohne Anmeldung umsehen';

  @override
  String get guestBookingsTitle => 'Melde dich an, um deine Buchungen zu sehen';

  @override
  String get guestBookingsMessage =>
      'Nach der Anmeldung findest du hier alle deine geplanten und vergangenen Cube-Sessions.';

  @override
  String get guestCalendarTitle => 'Deine Sessions im Kalender';

  @override
  String get guestCalendarMessage =>
      'Nach der Anmeldung siehst du hier deine geplanten und vergangenen Cube-Sessions im Kalender.';

  @override
  String get guestSettingsTitle => 'Nicht angemeldet';

  @override
  String get guestSettingsMessage =>
      'Melde dich an oder erstelle ein Konto, um Cubes zu buchen und deine Buchungen zu sehen.';

  @override
  String get bookingSignInToBook => 'Zum Buchen anmelden';

  @override
  String get validationEmail => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get validationPasswordRequired => 'Bitte gib dein Passwort ein.';

  @override
  String get showPassword => 'Passwort anzeigen';

  @override
  String get hidePassword => 'Passwort verbergen';

  @override
  String get loginForgotPassword => 'Passwort vergessen?';

  @override
  String get loginOr => 'oder';

  @override
  String get loginWithGoogle => 'Mit Google anmelden';

  @override
  String get loginNoAccount => 'Noch kein Konto?';

  @override
  String get loginRegisterLink => 'Registrieren';

  @override
  String get googleErrorGeneric => 'Die Anmeldung mit Google ist fehlgeschlagen.';

  @override
  String get googleErrorEmailUnverified => 'Deine Google-E-Mail-Adresse ist nicht bestätigt.';

  @override
  String get registerTitle => 'Registrieren';

  @override
  String get registerSubtitle => 'Erstelle dein bcube-Konto.';

  @override
  String get registerAcceptTerms => 'Ich stimme den AGB und der Datenschutzerklärung zu.';

  @override
  String get registerReadTerms => 'AGB lesen';

  @override
  String get registerTermsRequired => 'Bitte stimme den AGB und der Datenschutzerklärung zu.';

  @override
  String get registerButton => 'Konto erstellen';

  @override
  String get registerHaveAccount => 'Schon ein Konto?';

  @override
  String get registerLoginLink => 'Einloggen';

  @override
  String get firstNameLabel => 'Vorname';

  @override
  String get lastNameLabel => 'Nachname';

  @override
  String get phoneLabel => 'Telefonnummer';

  @override
  String get validationFirstName => 'Vorname ist erforderlich.';

  @override
  String get validationLastName => 'Nachname ist erforderlich.';

  @override
  String get validationPhone => 'Bitte gib eine gültige Telefonnummer ein.';

  @override
  String get validationPasswordLength => 'Das Passwort muss mindestens 8 Zeichen lang sein.';

  @override
  String get validationPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get validationCode => 'Bitte gib den 6-stelligen Code ein.';

  @override
  String get resetTitle => 'Passwort zurücksetzen';

  @override
  String get resetSubtitle => 'Gib deine E-Mail-Adresse ein, wir senden dir einen 6-stelligen Code.';

  @override
  String get resetSendCode => 'Code senden';

  @override
  String get resetCodeTitle => 'Code eingeben';

  @override
  String resetCodeSubtitle(String email) {
    return 'Wir haben einen 6-stelligen Code an $email gesendet.';
  }

  @override
  String get resetCodeLabel => 'Bestätigungscode';

  @override
  String get resetVerifyCode => 'Code bestätigen';

  @override
  String get resetResendCode => 'Code erneut senden';

  @override
  String get resetNewPasswordTitle => 'Neues Passwort';

  @override
  String get resetNewPasswordSubtitle => 'Wähle ein neues, sicheres Passwort für deinen Account.';

  @override
  String get newPasswordLabel => 'Neues Passwort';

  @override
  String get confirmPasswordLabel => 'Passwort wiederholen';

  @override
  String get resetSavePassword => 'Passwort speichern';

  @override
  String get resetRestartTitle => 'Zurücksetzen neu starten';

  @override
  String get resetRestartMessage => 'Der Vorgang ist abgelaufen. Bitte fordere einen neuen Code an.';

  @override
  String get resetRestart => 'Neuen Code anfordern';

  @override
  String get completeProfileTitle => 'Profil vervollständigen';

  @override
  String get completeProfileSubtitle => 'Für Buchungen brauchen wir noch ein paar Angaben.';

  @override
  String get completeProfileSave => 'Speichern und weiter';

  @override
  String get profileSaved => 'Profil gespeichert.';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get roleUser => 'Nutzer';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get logout => 'Abmelden';

  @override
  String get serverSection => 'Serververbindung';

  @override
  String get serverHint => 'Nur in Debug-Builds sichtbar. Leer lassen, um den Standard-Server zu verwenden.';

  @override
  String serverCurrent(String url) {
    return 'Aktuell: $url';
  }

  @override
  String get serverFieldLabel => 'Server-URL, z. B. http://192.168.0.95:4200';

  @override
  String get serverInvalid => 'Bitte gib eine gültige http(s)-Adresse ein.';

  @override
  String get serverSaved => 'Server gespeichert.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get paginationPrevious => 'Zurück';

  @override
  String get paginationNext => 'Weiter';

  @override
  String paginationPage(int current, int total) {
    return 'Seite $current von $total';
  }

  @override
  String get paginationLoading => 'Neue Seite wird geladen';

  @override
  String get errorNetwork => 'Die Serververbindung konnte nicht hergestellt werden.';

  @override
  String get errorUnauthorized => 'Die Sitzung ist nicht mehr gültig.';

  @override
  String get errorForbidden => 'Du hast keine Berechtigung für diese Aktion.';

  @override
  String get errorNotFound => 'Die angeforderten Daten wurden nicht gefunden.';

  @override
  String get errorConflict => 'Die Aktion konnte wegen eines Konflikts nicht ausgeführt werden.';

  @override
  String get errorBadRequest => 'Die Anfrage konnte nicht verarbeitet werden.';

  @override
  String get errorInvalidInput => 'Die eingegebenen Daten sind ungültig.';

  @override
  String get errorTooManyRequests => 'Zu viele Anfragen in kurzer Zeit. Bitte versuche es gleich erneut.';

  @override
  String get errorServer => 'Der Server ist momentan nicht verfügbar.';

  @override
  String get errorDecoding => 'Die Serverdaten konnten nicht verarbeitet werden.';

  @override
  String get errorUnknown => 'Die Anfrage konnte nicht abgeschlossen werden.';

  @override
  String get studiosLoading => 'Cubes werden geladen …';

  @override
  String get studiosEmptyTitle => 'Noch keine Cubes';

  @override
  String get studiosEmptyMessage => 'Sobald ein Cube buchbar ist, findest du ihn hier.';

  @override
  String pricePerHour(String price) {
    return '$price / Std.';
  }

  @override
  String get studioAbout => 'Über den Cube';

  @override
  String studioImageSemantics(int index, int count) {
    return 'Bild $index von $count';
  }

  @override
  String get studioCloseImage => 'Schließen';

  @override
  String get calendarPreviousMonth => 'Vorheriger Monat';

  @override
  String get calendarNextMonth => 'Nächster Monat';

  @override
  String get bookingSectionTitle => 'Termin wählen';

  @override
  String get bookingFrom => 'Von';

  @override
  String get bookingUntil => 'Bis';

  @override
  String get bookingBookedTimes => 'Bereits belegt';

  @override
  String get bookingDayFree => 'An diesem Tag ist noch alles frei.';

  @override
  String get bookingAvailabilityError =>
      'Belegte Zeiten konnten nicht geladen werden. Ohne sie kann nicht gebucht werden.';

  @override
  String get bookingProblemDayInPast => 'Buchungen in der Vergangenheit sind nicht möglich.';

  @override
  String get bookingProblemBeyondHorizon => 'So weit im Voraus kann noch nicht gebucht werden.';

  @override
  String get bookingProblemFullyBooked => 'Dieser Tag ist bereits ausgebucht.';

  @override
  String get bookingProblemEndNotAfterStart => 'Die Endzeit muss nach der Startzeit liegen.';

  @override
  String bookingProblemStartTooSoon(int minutes) {
    return 'Buchungen sind bis spätestens $minutes Minuten vor Beginn möglich.';
  }

  @override
  String get bookingProblemOverlap => 'Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung.';

  @override
  String get bookingNotBookable => 'Dieser Cube kann gerade nicht gebucht werden.';

  @override
  String get bookingContinue => 'Weiter';

  @override
  String bookingPickTime(String label) {
    return '$label wählen';
  }

  @override
  String durationHours(int hours) {
    return '$hours Std.';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get checkoutTitle => 'Buchung prüfen';

  @override
  String get checkoutStudio => 'Cube';

  @override
  String get checkoutDate => 'Datum';

  @override
  String get checkoutTime => 'Uhrzeit';

  @override
  String get checkoutDuration => 'Dauer';

  @override
  String get checkoutTotal => 'Gesamt';

  @override
  String get checkoutBook => 'Jetzt buchen';

  @override
  String get checkoutPaymentTitle => 'Zahlung offen';

  @override
  String checkoutPaymentMessage(String amount) {
    return 'Der Termin ist für dich reserviert, aber noch nicht bezahlt ($amount). Schließe die Zahlung ab oder verwirf die Buchung, um den Termin wieder freizugeben.';
  }

  @override
  String get checkoutDiscard => 'Buchung verwerfen';

  @override
  String get checkoutDiscarded => 'Die Buchung wurde verworfen.';

  @override
  String get checkoutBookPaid => 'Zahlungspflichtig buchen';

  @override
  String checkoutDiscount(String code) {
    return 'Gutschein $code';
  }

  @override
  String get checkoutVoucherTitle => 'Gutschein';

  @override
  String get checkoutVoucherField => 'Gutscheincode';

  @override
  String get checkoutVoucherApply => 'Einlösen';

  @override
  String get checkoutVoucherRemove => 'Gutschein entfernen';

  @override
  String checkoutVoucherApplied(String code, String amount) {
    return '„$code“ angewendet: −$amount';
  }

  @override
  String get checkoutVoucherInvalid => 'Der Gutschein konnte nicht angewendet werden.';

  @override
  String checkoutCancellationNote(int hours, int percent, int noRefundHours) {
    return 'Kostenlos stornierbar bis $hours Stunden vor Beginn, bis $noRefundHours Stunden vorher werden $percent % erstattet, danach nichts.';
  }

  @override
  String checkoutHoldNote(int minutes) {
    return 'Der Termin bleibt $minutes Minuten für dich reserviert. Danach wird er wieder freigegeben und nichts abgebucht.';
  }

  @override
  String get checkoutCardCheckTitle => 'Kartenprüfung offen';

  @override
  String get checkoutCardCheckMessage =>
      'Dein Gutschein deckt die Buchung vollständig ab. Zum Schutz vor Missbrauch prüfen wir trotzdem eine Karte, ohne sie zu belasten.';

  @override
  String get checkoutPay => 'Jetzt bezahlen';

  @override
  String get checkoutCheckCard => 'Karte prüfen';

  @override
  String get checkoutPaying => 'Zahlung läuft …';

  @override
  String get checkoutConfirming => 'Zahlung wird bestätigt …';

  @override
  String get checkoutPaymentFailed => 'Die Zahlung ist fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get checkoutPaymentNotConfirmed =>
      'Die Zahlung konnte nicht bestätigt werden. Die Buchung wurde nicht abgeschlossen; bitte buche erneut.';

  @override
  String get checkoutConfirmationPending =>
      'Die Bestätigung dauert länger als erwartet. Bitte prüfe deine Buchungen in Kürze erneut.';

  @override
  String get paymentsTitle => 'Zahlungsverlauf';

  @override
  String get paymentsLoading => 'Zahlungen werden geladen …';

  @override
  String get paymentsEmptyTitle => 'Noch keine Zahlungen';

  @override
  String get paymentsEmptyMessage => 'Sobald du einen Cube buchst, findest du die Zahlung und die Rechnung hier.';

  @override
  String get paymentsInvoice => 'Rechnung';

  @override
  String paymentsCreditNote(String amount) {
    return 'Gutschrift $amount';
  }

  @override
  String paymentsDiscount(String amount) {
    return 'Gutschein −$amount';
  }

  @override
  String paymentsRefunded(String amount) {
    return 'Erstattet $amount';
  }

  @override
  String get paymentStatusPending => 'Ausstehend';

  @override
  String get paymentStatusRequiresPayment => 'Zahlung ausstehend';

  @override
  String get paymentStatusRequiresCardVerification => 'Kartenprüfung ausstehend';

  @override
  String get paymentStatusSucceeded => 'Bezahlt';

  @override
  String get paymentStatusFailed => 'Fehlgeschlagen';

  @override
  String get paymentStatusFree => 'Kostenlos';

  @override
  String get paymentStatusRefunded => 'Erstattet';

  @override
  String get paymentStatusPartiallyRefunded => 'Teilweise erstattet';

  @override
  String get paymentStatusCancelled => 'Abgebrochen';

  @override
  String get paymentStatusUnknown => 'Unbekannt';

  @override
  String get bookingsLoading => 'Buchungen werden geladen …';

  @override
  String get bookingsEmptyTitle => 'Noch keine Buchungen';

  @override
  String get bookingsEmptyMessage => 'Buche einen Cube – deine Termine erscheinen dann hier.';

  @override
  String get bookingsEmptyAction => 'Cubes ansehen';

  @override
  String get bookingStudioDeleted => 'Cube gelöscht';

  @override
  String get bookingStatusConfirmed => 'Bestätigt';

  @override
  String get bookingStatusPending => 'Ausstehend';

  @override
  String get bookingStatusDone => 'Abgeschlossen';

  @override
  String get bookingStatusCancelled => 'Storniert';

  @override
  String get bookingStatusFailed => 'Fehlgeschlagen';

  @override
  String bookingTimeRange(String start, String end) {
    return '$start – $end Uhr';
  }

  @override
  String bookingDetailTitle(int id) {
    return 'Buchung #$id';
  }

  @override
  String get bookingDetailLoading => 'Buchung wird geladen …';

  @override
  String get bookingDetailDate => 'Datum';

  @override
  String get bookingDetailTime => 'Zeit';

  @override
  String get bookingDetailAddress => 'Adresse';

  @override
  String get bookingDetailCreatedAt => 'Gebucht am';

  @override
  String get bookingDetailPaid => 'Betrag';

  @override
  String get bookingAccessCode => 'Zutrittscode';

  @override
  String get bookingAccessCodeHint => 'Gib diesen Code während deiner Buchung am Schloss des Cubes ein.';

  @override
  String bookingAccessCodeValidity(String from, String until) {
    return 'Gültig von $from bis $until';
  }

  @override
  String get bookingAccessCodeCopy => 'Code kopieren';

  @override
  String get bookingAccessCodeCopied => 'Zutrittscode kopiert';

  @override
  String get bookingCancel => 'Buchung stornieren';

  @override
  String get bookingCancelTitle => 'Buchung stornieren?';

  @override
  String bookingCancelMessage(String studio, String date) {
    return 'Deine Buchung im $studio am $date wird storniert.';
  }

  @override
  String bookingCancelRefund(int percent) {
    return '$percent % der Zahlung werden automatisch erstattet.';
  }

  @override
  String get bookingCancelConfirm => 'Stornieren';

  @override
  String get bookingCancelKeep => 'Behalten';

  @override
  String get bookingCancelPolicy =>
      'Bis 48 Stunden vor Beginn wird alles erstattet, bis 24 Stunden vorher 50 %, danach nichts. Nach Beginn ist keine Stornierung mehr möglich.';

  @override
  String get calendarLoading => 'Kalender wird geladen …';

  @override
  String get calendarMonthEmpty => 'In diesem Monat gibt es keine geplanten oder abgeschlossenen Cube-Sessions.';

  @override
  String get calendarDayEmpty => 'Für diesen Tag gibt es keine geplanten oder abgeschlossenen Cube-Sessions.';

  @override
  String get calendarShowMonth => 'Ganzer Monat';

  @override
  String get calendarAllBookings => 'Alle Buchungen';

  @override
  String get mapLoading => 'Karte wird geladen …';

  @override
  String get mapErrorTitle => 'Cubes konnten nicht geladen werden';

  @override
  String get mapEmptyTitle => 'Noch keine Cubes auf der Karte';

  @override
  String get mapEmptyMessage => 'Sobald ein Cube einen Standort hat, erscheint er hier.';

  @override
  String get settingsLegal => 'Info & Rechtliches';

  @override
  String get legalImprint => 'Impressum';

  @override
  String get legalPrivacy => 'Datenschutz';

  @override
  String get legalTerms => 'AGB';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileGoogleHint =>
      'Name und E-Mail kommen von deinem Google-Konto und können hier nicht geändert werden.';

  @override
  String get profileDelete => 'Konto löschen';

  @override
  String get profileDeleteTitle => 'Konto löschen?';

  @override
  String get profileDeleteMessage =>
      'Dein Konto und deine Daten werden endgültig gelöscht. Das kann nicht rückgängig gemacht werden. Offene Buchungen musst du vorher stornieren.';

  @override
  String get profileDeleteConfirm => 'Endgültig löschen';

  @override
  String get profileDeleted => 'Dein Konto wurde gelöscht.';

  @override
  String get passwordChangeTitle => 'Passwort ändern';

  @override
  String passwordChangeIntro(String email) {
    return 'Wir schicken dir einen 6-stelligen Code an $email. Damit legst du ein neues Passwort fest.';
  }

  @override
  String get passwordChangeSendCode => 'Code senden';

  @override
  String get bookingsFilterAll => 'Alle Cubes';

  @override
  String get bookingsFilteredEmpty => 'Keine Buchungen in diesem Cube.';

  @override
  String get adminBookingsEmpty => 'Keine Buchungen gefunden.';

  @override
  String get adminFilterAllUsers => 'Alle Nutzer';

  @override
  String get adminFilterPickUser => 'Nutzer auswählen';

  @override
  String get adminFilterSearch => 'Name suchen';

  @override
  String get adminFilterReset => 'Filter zurücksetzen';

  @override
  String get bookingCustomer => 'Kunde';

  @override
  String get bookingCustomerId => 'Kunden-ID';

  @override
  String get bookingCustomerName => 'Name';

  @override
  String get bookingCustomerDeleted => 'Konto gelöscht';

  @override
  String get adminUsersLoading => 'Nutzer werden geladen …';

  @override
  String get adminUsersEmpty => 'Keine Nutzer gefunden.';

  @override
  String adminUserTitle(int id) {
    return 'Nutzer #$id';
  }

  @override
  String get adminUserLoading => 'Nutzer wird geladen …';

  @override
  String get adminUserRoleAdmin => 'Administrator';

  @override
  String get adminUserRoleHint => 'Administratoren verwalten Cubes, Nutzer, Buchungen und Gutscheine.';

  @override
  String get adminUserGoogle => 'Google-Konto';

  @override
  String get adminUserSaved => 'Nutzer gespeichert.';

  @override
  String get adminUserSelf =>
      'Das ist dein eigenes Konto. Rolle und Löschen sind hier gesperrt; deine Daten änderst du im Profil.';

  @override
  String get adminUserOpenProfile => 'Zum Profil';

  @override
  String get adminUserDelete => 'Nutzer löschen';

  @override
  String get adminUserDeleteTitle => 'Nutzer löschen?';

  @override
  String adminUserDeleteMessage(String name) {
    return '$name und alle Daten des Kontos werden endgültig gelöscht. Offene Buchungen müssen vorher storniert werden.';
  }

  @override
  String get adminUserDeleted => 'Nutzer gelöscht.';

  @override
  String get settingsVouchers => 'Gutscheine';

  @override
  String get settingsVouchersHint => 'Anlegen und deaktivieren';

  @override
  String get adminVouchersLoading => 'Gutscheine werden geladen …';

  @override
  String get adminVouchersEmpty => 'Noch keine Gutscheine.';

  @override
  String get adminVoucherNew => 'Neuer Gutschein';

  @override
  String get adminVoucherActive => 'Aktiv';

  @override
  String get adminVoucherInactive => 'Deaktiviert';

  @override
  String get adminVoucherExpired => 'Abgelaufen';

  @override
  String adminVoucherExpires(String date) {
    return 'Gültig bis $date';
  }

  @override
  String adminVoucherLimits(int perUser, String total) {
    return '$perUser× pro Person$total';
  }

  @override
  String adminVoucherTotalLimit(int total) {
    return ', insgesamt $total×';
  }

  @override
  String get adminVoucherCardCheck => 'Kartenprüfung';

  @override
  String get adminVoucherDeactivate => 'Deaktivieren';

  @override
  String get adminVoucherDeactivateTitle => 'Gutschein deaktivieren?';

  @override
  String adminVoucherDeactivateMessage(String code) {
    return '$code kann danach nicht mehr eingelöst werden. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get adminVoucherDeactivated => 'Gutschein deaktiviert.';

  @override
  String voucherDiscountPercent(int percent) {
    return '$percent % Rabatt';
  }

  @override
  String voucherDiscountAmount(String amount) {
    return '$amount Rabatt';
  }

  @override
  String voucherDiscountHours(String hours) {
    return '$hours Std. gratis';
  }

  @override
  String get adminVoucherCode => 'Code';

  @override
  String get adminVoucherCodeHint => 'Wird in Großbuchstaben gespeichert, z. B. SOMMER25';

  @override
  String get adminVoucherName => 'Bezeichnung';

  @override
  String get adminVoucherNameHint => 'Wird beim Buchen angezeigt';

  @override
  String get adminVoucherType => 'Art';

  @override
  String get adminVoucherTypePercent => 'Prozent';

  @override
  String get adminVoucherTypeAmount => 'Betrag';

  @override
  String get adminVoucherTypeHours => 'Freistunden';

  @override
  String get adminVoucherPercent => 'Rabatt in %';

  @override
  String get adminVoucherAmount => 'Betrag in €';

  @override
  String get adminVoucherHours => 'Stunden';

  @override
  String get adminVoucherPerUser => 'Einlösungen pro Person';

  @override
  String get adminVoucherTotal => 'Einlösungen insgesamt (optional)';

  @override
  String get adminVoucherExpiry => 'Ablaufdatum';

  @override
  String get adminVoucherNoExpiry => 'Kein Ablaufdatum';

  @override
  String get adminVoucherCardCheckHint =>
      'Bei Gutscheinen, die die ganze Buchung decken: Karte prüfen (ohne Abbuchung) gegen Mehrfachnutzung.';

  @override
  String get adminVoucherCreate => 'Gutschein anlegen';

  @override
  String get adminVoucherCreated => 'Gutschein angelegt.';

  @override
  String get validationVoucherCode => 'Bitte einen Code ohne Leerzeichen eingeben.';

  @override
  String get validationVoucherName => 'Bitte eine Bezeichnung eingeben.';

  @override
  String get validationPercent => 'Bitte eine Zahl von 1 bis 100 eingeben.';

  @override
  String get validationPositiveAmount => 'Bitte einen Betrag über 0 eingeben.';

  @override
  String get validationPositiveHours => 'Bitte eine Stundenanzahl über 0 eingeben (Viertelstunden: 0,25).';

  @override
  String get validationPositiveCount => 'Bitte eine ganze Zahl ab 1 eingeben.';

  @override
  String get adminUserPayments => 'Zahlungen ansehen';

  @override
  String adminUserPaymentsTitle(String name) {
    return 'Zahlungen von $name';
  }

  @override
  String get adminStudioNew => 'Neuer Cube';

  @override
  String get adminStudioTitle => 'Cube bearbeiten';

  @override
  String get adminStudioLoading => 'Cube wird geladen …';

  @override
  String get adminStudioSmartlock => 'Smartlock-ID';

  @override
  String get adminStudioName => 'Name';

  @override
  String get adminStudioDescription => 'Beschreibung';

  @override
  String get adminStudioStreet => 'Straße';

  @override
  String get adminStudioPlz => 'Postleitzahl';

  @override
  String get adminStudioCity => 'Stadt';

  @override
  String get adminStudioCountry => 'Land';

  @override
  String get adminStudioRate => 'Preis pro Stunde in €';

  @override
  String get adminStudioAddress => 'Adresse';

  @override
  String adminStudioCoordinates(String lat, String lon) {
    return 'Koordinaten: $lat, $lon';
  }

  @override
  String get adminStudioImages => 'Bilder';

  @override
  String adminStudioImagesHint(int count) {
    return 'Genau $count Bilder; das erste ist das Vorschaubild.';
  }

  @override
  String adminStudioImagesCount(int current, int count) {
    return '$current von $count';
  }

  @override
  String get adminStudioImagesAdd => 'Bilder hinzufügen';

  @override
  String get adminStudioImageRemove => 'Bild entfernen';

  @override
  String get adminStudioImageLeft => 'Nach vorne';

  @override
  String adminStudioImagesMissing(int count) {
    return 'Bitte genau $count Bilder auswählen.';
  }

  @override
  String get adminStudioImagesFailed => 'Die Bilder konnten nicht gelesen werden.';

  @override
  String get adminStudioCreate => 'Cube anlegen';

  @override
  String get adminStudioCreated => 'Cube angelegt.';

  @override
  String get adminStudioSaved => 'Cube gespeichert.';

  @override
  String get adminStudioInactive => 'Inaktiv';

  @override
  String get adminStudioDelete => 'Cube löschen';

  @override
  String get adminStudioDeleteTitle => 'Cube löschen?';

  @override
  String adminStudioDeleteMessage(String name) {
    return '$name wird endgültig gelöscht. Alle Buchungen dieses Cubes werden storniert, bezahlte erstattet und die Zugangscodes widerrufen.';
  }

  @override
  String get adminStudioDeleted => 'Cube gelöscht.';

  @override
  String get validationRequiredField => 'Bitte ausfüllen.';

  @override
  String validationMaxLength(int max) {
    return 'Höchstens $max Zeichen.';
  }

  @override
  String get validationPlz => 'Bitte eine gültige Postleitzahl eingeben.';

  @override
  String get validationWholeNumber => 'Bitte eine ganze Zahl eingeben.';

  @override
  String get adminRefund => 'Erstatten';

  @override
  String get adminRefundTitle => 'Zahlung erstatten';

  @override
  String adminRefundMessage(String paid, String refunded) {
    return 'Bezahlt $paid, bereits erstattet $refunded. Welcher Anteil des bezahlten Betrags soll zurück?';
  }

  @override
  String adminRefundAmount(String amount) {
    return 'Erstattet werden $amount.';
  }

  @override
  String get adminRefundHint =>
      'Die Buchung bleibt bestehen. Für Storno mit Erstattung „Buchung stornieren“ verwenden.';

  @override
  String get adminRefundDone => 'Erstattung veranlasst.';

  @override
  String get adminStudioActive => 'Buchbar';

  @override
  String get adminStudioActiveHint =>
      'Aus: Der Cube ist für Kund:innen ausgeblendet und kann nicht gebucht werden. Bestehende Buchungen bleiben.';

  @override
  String get adminStudioPosition => 'Position auf der Karte';

  @override
  String get adminStudioPositionHint => 'Tippe auf die Karte, um den Pin zu setzen.';

  @override
  String get adminStudioPositionAuto => 'Ohne gesetzten Pin wird die Position aus der Adresse bestimmt.';

  @override
  String get adminStudioPositionAutoEdit =>
      'Ohne verschobenen Pin bleibt die Position; bei geänderter Adresse wird sie neu bestimmt.';

  @override
  String get adminStudioPositionManual => 'Pin von Hand gesetzt.';

  @override
  String get adminStudioPositionReset => 'Aus Adresse bestimmen';

  @override
  String visitCheckInOpensAt(String time) {
    return 'Einchecken ab $time Uhr';
  }

  @override
  String get visitCodeAfterCheckIn =>
      'Den Zutrittscode bekommst du eine Stunde vor Beginn, hier und per E-Mail. Sobald du ihn an der Tür eingibst, checkst du ein.';

  @override
  String get visitCheckInTitle => 'Einchecken';

  @override
  String get visitCheckInHint => 'Sag uns kurz, ob im Cube alles in Ordnung ist.';

  @override
  String get visitCheckIn => 'Einchecken';

  @override
  String get visitCheckOutTitle => 'Auschecken';

  @override
  String get visitCheckOutHint => 'Fertig? Checke aus und sag uns, ob du den Cube in Ordnung hinterlässt.';

  @override
  String get visitCheckOut => 'Auschecken';

  @override
  String visitCheckedInAt(String time) {
    return 'Eingecheckt um $time Uhr';
  }

  @override
  String visitCheckedOutAt(String time) {
    return 'Ausgecheckt um $time Uhr';
  }

  @override
  String get visitNotCheckedIn => 'Nicht eingecheckt';

  @override
  String get visitDetailCheckedIn => 'Eingecheckt';

  @override
  String get visitDetailCheckedOut => 'Ausgecheckt';

  @override
  String get visitReportQuestion => 'Ist im Cube alles in Ordnung?';

  @override
  String get visitFine => 'Alles in Ordnung';

  @override
  String get visitFineHint => 'Sauber, nichts kaputt, alles da.';

  @override
  String get visitProblem => 'Problem melden';

  @override
  String get visitProblemHint => 'Etwas ist kaputt, schmutzig oder fehlt.';

  @override
  String get visitDescription => 'Was ist los?';

  @override
  String get visitDescriptionHint => 'z. B. Die Lampe über dem Spiegel geht nicht.';

  @override
  String get visitDescriptionRequired => 'Bitte beschreibe das Problem.';

  @override
  String visitPhotos(int count, int max) {
    return 'Fotos ($count von $max)';
  }

  @override
  String get visitPhotosHint => 'Fotos helfen uns, das Problem schnell zu beheben.';

  @override
  String get visitAddPhoto => 'Foto hinzufügen';

  @override
  String get visitTakePhoto => 'Foto aufnehmen';

  @override
  String get visitChoosePhoto => 'Aus der Mediathek';

  @override
  String visitRemovePhoto(int index) {
    return 'Foto $index entfernen';
  }

  @override
  String get visitChooseCondition => 'Bitte wähle aus, ob alles in Ordnung ist.';

  @override
  String get settingsIncidents => 'Meldungen';

  @override
  String get settingsIncidentsHint => 'Probleme, die Kund:innen beim Ein- und Auschecken melden';

  @override
  String settingsIncidentsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Meldungen',
      one: '1 offene Meldung',
      zero: 'Keine offenen Meldungen',
    );
    return '$_temp0';
  }

  @override
  String get incidentsLoading => 'Meldungen werden geladen …';

  @override
  String get incidentsEmpty => 'Keine Meldungen.';

  @override
  String get incidentsFilterAll => 'Alle';

  @override
  String get incidentStatusOpen => 'Offen';

  @override
  String get incidentStatusInProgress => 'In Bearbeitung';

  @override
  String get incidentStatusResolved => 'Erledigt';

  @override
  String incidentTitle(int id) {
    return 'Meldung #$id';
  }

  @override
  String get incidentAtCheckIn => 'Beim Einchecken';

  @override
  String get incidentAtCheckOut => 'Beim Auschecken';

  @override
  String incidentPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
      zero: 'Keine Fotos',
    );
    return '$_temp0';
  }

  @override
  String incidentPhoto(int index) {
    return 'Foto $index';
  }

  @override
  String get incidentReportedAt => 'Gemeldet am';

  @override
  String get incidentResolvedAt => 'Erledigt am';

  @override
  String get incidentCustomer => 'Gemeldet von';

  @override
  String get incidentBooking => 'Buchung';

  @override
  String get incidentPrevious => 'Vorherige Buchung im Cube';

  @override
  String get incidentPreviousHint => 'Wer den Cube zuletzt benutzt hat.';

  @override
  String get incidentPreviousNone => 'Keine vorherige Buchung.';

  @override
  String incidentPreviousCheckedOut(String time) {
    return 'Ausgecheckt um $time Uhr';
  }

  @override
  String get incidentPreviousNotCheckedOut => 'Nicht ausgecheckt';

  @override
  String get incidentHandling => 'Bearbeitung';

  @override
  String get incidentStatus => 'Status';

  @override
  String get incidentNote => 'Notiz (intern)';

  @override
  String get incidentSave => 'Speichern';

  @override
  String get incidentSaved => 'Meldung gespeichert';

  @override
  String get incidentOpenBooking => 'Buchung öffnen';

  @override
  String get reminderStartTitle => '🎶 Gleich geht\'s los';

  @override
  String reminderStartBody(String studio, String start) {
    return 'Deine Session im $studio beginnt um $start Uhr. Gib deinen Code an der Tür ein und checke ein. Viel Spaß beim Spielen!';
  }

  @override
  String reminderEndTitle(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Noch $minutes Minuten',
      one: 'Noch 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String reminderEndBody(String studio, String end) {
    return 'Deine Session im $studio endet um $end Uhr. Zeit für den letzten Take, dann bitte auschecken. 🎤';
  }

  @override
  String get reminderStudioFallback => 'Cube';

  @override
  String get reminderChannelName => 'Buchungserinnerungen';

  @override
  String get reminderChannelDescription => 'Vor Beginn und vor Ende deiner Buchungen';

  @override
  String get settingsReminders => 'Erinnerungen';

  @override
  String settingsRemindersHint(int start, String end) {
    return '$start Min. vor Beginn und $end Min. vor Ende deiner Buchungen';
  }

  @override
  String get settingsRemindersDenied =>
      'Mitteilungen sind für bcube ausgeschaltet. Erlaube sie in den Systemeinstellungen.';

  @override
  String get registerReadPrivacy => 'Datenschutz lesen';

  @override
  String get registerConfirmAdult => 'Ich bin mindestens 18 Jahre alt.';

  @override
  String get registerAdultRequired => 'Bitte bestätige, dass du mindestens 18 Jahre alt bist.';

  @override
  String get termsUpdateTitle => 'Nutzungsbedingungen';

  @override
  String get termsUpdateSubtitle =>
      'Bitte stimme unseren aktuellen AGB und der Datenschutzerklärung zu, um bcube weiter zu nutzen.';

  @override
  String get termsUpdateAccept => 'Zustimmen';

  @override
  String studioCapacity(int count) {
    return 'Bis $count Personen';
  }

  @override
  String studioSize(int sqm) {
    return '$sqm m²';
  }

  @override
  String get studioEquipment => 'Ausstattung';

  @override
  String get studioHouseRules => 'Hausregeln';

  @override
  String get studioAccessAdmin => 'Zugang';

  @override
  String get studioAccessAdminHint =>
      'Nur für Admins sichtbar. Kund:innen sehen den Zugang bei einer bestätigten Buchung.';

  @override
  String get bookingAccessInstructions => 'So kommst du hinein';

  @override
  String get adminStudioRoom => 'Raum & Ausstattung';

  @override
  String get adminStudioCapacity => 'Personen (max.)';

  @override
  String get adminStudioSize => 'Größe in m²';

  @override
  String get adminStudioEquipment => 'Ausstattung';

  @override
  String adminStudioEquipmentHint(int max) {
    return 'Höchstens $max Einträge, in der angezeigten Reihenfolge.';
  }

  @override
  String get adminStudioEquipmentCategory => 'Kategorie';

  @override
  String get adminStudioEquipmentName => 'Bezeichnung';

  @override
  String get adminStudioEquipmentUp => 'Nach oben';

  @override
  String get adminStudioEquipmentRemove => 'Entfernen';

  @override
  String get adminStudioEquipmentAdd => 'Eintrag hinzufügen';

  @override
  String get adminStudioHouseRules => 'Hausregeln (optional)';

  @override
  String get adminStudioAccessInstructions => 'Zugang (optional)';

  @override
  String get adminStudioAccessInstructionsHint =>
      'Eingang, Stockwerk, Schlüsselbox: sehen Kund:innen erst bei einer bestätigten Buchung.';

  @override
  String validationNumberRange(int min, int max) {
    return 'Bitte eine Zahl von $min bis $max eingeben.';
  }

  @override
  String get settingsPaymentMethods => 'Zahlungsmethoden';

  @override
  String get settingsPaymentMethodsHint => 'Gespeicherte Karten ansehen und entfernen';

  @override
  String get settingsLocks => 'Schlösser';

  @override
  String get settingsLocksHint => 'Status, Batterie und Codes der Nuki-Schlösser';

  @override
  String get settingsAudit => 'Protokoll';

  @override
  String get settingsAuditHint => 'Was Admins geändert haben';

  @override
  String get settingsEmailReminders => 'Erinnerung per E-Mail';

  @override
  String get settingsEmailRemindersHint => 'Eine E-Mail am Tag vor deiner Buchung, wenn du früher gebucht hast.';

  @override
  String get paymentMethodsLoading => 'Karten werden geladen…';

  @override
  String get paymentMethodsEmpty =>
      'Keine gespeicherten Karten. Beim Bezahlen kannst du eine Karte für das nächste Mal speichern.';

  @override
  String paymentMethodsValidUntil(String expiry) {
    return 'Gültig bis $expiry';
  }

  @override
  String get paymentMethodsHint => 'Deine Karten speichert unser Zahlungsdienstleister Stripe, nicht bcube.';

  @override
  String get paymentMethodsRemove => 'Entfernen';

  @override
  String get paymentMethodsRemoveTitle => 'Karte entfernen';

  @override
  String paymentMethodsRemoveMessage(String card) {
    return '$card wird aus deinem Konto entfernt. Du kannst sie bei der nächsten Zahlung wieder speichern.';
  }

  @override
  String get locksLoading => 'Schlösser werden geladen…';

  @override
  String get locksMockMode =>
      'Nuki-Testmodus aktiv: Es werden keine echten Codes gesendet, Status und Batterie sind unbekannt. Vor dem Start abschalten (NUKI_MOCK_ENABLED=false).';

  @override
  String get locksNukiUnreachable => 'Nuki ist gerade nicht erreichbar. Angezeigt werden nur unsere eigenen Daten.';

  @override
  String get locksEmpty => 'Keine Schlösser.';

  @override
  String get locksUnknown => 'Nuki kennt dieses Schloss nicht – Smartlock-ID im Cube prüfen';

  @override
  String get locksOffline => 'Offline – neue Codes erreichen das Schloss nicht';

  @override
  String get locksBatteryLow => 'Batterie fast leer';

  @override
  String locksFailedRemovals(int count) {
    return '$count Code(s) ließen sich nicht entfernen – in der Nuki-App prüfen';
  }

  @override
  String get locksNoCube => 'Keinem Cube zugeordnet';

  @override
  String get locksOpenRemotely => 'Tür aus der Ferne öffnen';

  @override
  String get locksOpenTitle => 'Tür jetzt öffnen?';

  @override
  String get locksOpenReason => 'Warum? (steht im Protokoll)';

  @override
  String get locksOpenReasonHint => 'z. B. Code geht nicht, Buchung #42';

  @override
  String get locksOpenNow => 'Jetzt öffnen';

  @override
  String get locksOnline => 'Online';

  @override
  String get locksOfflineShort => 'Offline';

  @override
  String locksBattery(int percent) {
    return 'Batterie $percent %';
  }

  @override
  String get locksBatteryCritical => 'Batterie kritisch';

  @override
  String get locksBatteryOk => 'Batterie ok';

  @override
  String get locksDoorOpen => 'Tür offen';

  @override
  String get locksDoorClosed => 'Tür zu';

  @override
  String locksActiveCodes(int count) {
    return '$count aktive Codes';
  }

  @override
  String locksPendingRemovals(int count) {
    return '$count werden entfernt';
  }

  @override
  String locksFallbackName(int id) {
    return 'Schloss $id';
  }

  @override
  String get locksCubeInactive => 'nicht buchbar';

  @override
  String get auditLoading => 'Protokoll wird geladen…';

  @override
  String get auditEmpty => 'Noch keine Einträge.';

  @override
  String auditDeletedActor(int id) {
    return 'Konto #$id (gelöscht)';
  }

  @override
  String get auditSystem => 'System';

  @override
  String get settingsNotifications => 'Benachrichtigungen';

  @override
  String get settingsNotificationsHint => 'Erinnerungen vor deinen Buchungen';

  @override
  String get notificationsInfo =>
      'Buchungsbestätigungen, Türcodes, Rechnungen und Stornierungen bekommst du immer per E-Mail.';

  @override
  String get settingsSectionAdmin => 'Verwaltung';

  @override
  String get logoutConfirmMessage => 'Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.';

  @override
  String get profileAddress => 'Adresse';

  @override
  String get addressStreet => 'Straße und Hausnummer';

  @override
  String get addressPlz => 'PLZ';

  @override
  String get addressCity => 'Ort';

  @override
  String get addressCountry => 'Land';

  @override
  String get validationStreet => 'Straße und Hausnummer sind erforderlich.';

  @override
  String get validationPlzRequired => 'PLZ ist erforderlich.';

  @override
  String get validationCity => 'Ort ist erforderlich.';

  @override
  String get validationCountry => 'Land ist erforderlich.';

  @override
  String studioEquipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Geräte', one: '1 Gerät');
    return '$_temp0';
  }

  @override
  String get settingsPersonal => 'Persönliche Daten';

  @override
  String get settingsAddressMissing => 'Noch keine Adresse hinterlegt';

  @override
  String get settingsPasswordHint => 'Neues Passwort mit Code per E-Mail';

  @override
  String get profileAddressHint => 'Steht auf deinen Rechnungen.';

  @override
  String get logoutDone => 'Erfolgreich abgemeldet.';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get loginWithApple => 'Mit Apple anmelden';

  @override
  String get appleErrorGeneric => 'Die Anmeldung mit Apple ist fehlgeschlagen.';

  @override
  String get profileAppleHint =>
      'Vorname, Nachname und E-Mail stammen von deiner Apple-ID und können hier nicht geändert werden.';

  @override
  String get adminUserApple => 'Apple';

  @override
  String get verifyEmailTitle => 'E-Mail-Adresse bestätigen';

  @override
  String verifyEmailSubtitle(String email) {
    return 'Wir haben einen 6-stelligen Code an $email geschickt. Gib ihn hier ein, um die Adresse zu bestätigen.';
  }

  @override
  String get verifyEmailConfirm => 'Bestätigen';

  @override
  String get verifyEmailBackToLogin => 'Zurück zur Anmeldung';

  @override
  String get verifyEmailChangeTitle => 'Neue E-Mail-Adresse bestätigen';

  @override
  String get verifyEmailChangeDone => 'Deine neue E-Mail-Adresse ist bestätigt.';

  @override
  String get verifyEmailSpamHint => 'Keine Mail bekommen? Schau im Spam-Ordner nach. Der Code gilt 15 Minuten.';

  @override
  String get verifyEmailDone => 'Deine E-Mail-Adresse ist bestätigt. Willkommen bei bcube!';

  @override
  String get myCubeTitle => 'Mein Cube';

  @override
  String get myCubeSettingsHint => 'Dein Licht im Cube: Helligkeit, Farbe, Szene.';

  @override
  String get myCubeSaved => 'Dein Lichtprofil ist gespeichert, in der App und im Web.';

  @override
  String get myCubePreview => 'Vorschau des Lichts';

  @override
  String get myCubeOff => 'Licht aus';

  @override
  String myCubeBrightness(int percent) {
    return 'Helligkeit $percent %';
  }

  @override
  String get myCubeNote =>
      'Noch ist kein Studio angebunden: Dein Profil ist gespeichert und wird später beim Betreten angewendet.';

  @override
  String get myCubeModeWhite => 'Weiß';

  @override
  String get myCubeModeColor => 'Farbe';

  @override
  String get myCubeModeScene => 'Szene';

  @override
  String myCubeColorTem(int kelvin) {
    return 'Farbtemperatur $kelvin K';
  }

  @override
  String get myCubeSceneSunset => 'Sonnenuntergang';

  @override
  String get myCubeSceneOcean => 'Ozean';

  @override
  String get myCubeSceneForest => 'Wald';

  @override
  String get myCubeSceneCampfire => 'Lagerfeuer';

  @override
  String get myCubeSave => 'Speichern';

  @override
  String get offlineCheckInSaved =>
      'Eingecheckt, auch ohne Netz. Dein Code ist da; der Bericht geht raus, sobald du wieder Empfang hast. Viel Spaß! 🎶';

  @override
  String get offlineCheckOutSaved =>
      'Ausgecheckt, auch ohne Netz. Wir senden es, sobald du wieder Empfang hast. Danke und bis bald! 🎵';

  @override
  String get offlinePendingNote => 'Noch nicht gesendet: Das holen wir automatisch nach, sobald du wieder Netz hast.';

  @override
  String get offlinePassTitle => 'Kein Netz? Kein Problem.';

  @override
  String get offlinePassHint =>
      'Deine Buchung ist auf dem Handy gespeichert. Einchecken und den Türcode sehen geht auch offline.';

  @override
  String offlineTodayBanner(String studio, String time) {
    return '$studio, $time: dein Zutritt ist auf dem Handy, auch ohne Netz.';
  }

  @override
  String get settingsAbout => 'Über bcube';

  @override
  String get accessCodePendingTitle => 'Dein Türcode wird gerade erstellt';

  @override
  String get accessCodePendingBody =>
      'Das Türschloss war kurz nicht erreichbar. Wir versuchen es automatisch weiter und unser Team ist informiert. Zieh die Seite in ein paar Minuten nach unten, um sie neu zu laden. Kommst du vor Ort nicht hinein, ruf die Nummer am Schild an der Tür an.';
}
