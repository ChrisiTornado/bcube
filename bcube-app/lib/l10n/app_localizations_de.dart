// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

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
  String get comingSoonTitle => 'Bald verfügbar';

  @override
  String get comingSoonMessage => 'Dieser Bereich wird gerade gebaut.';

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
  String get validationEmail => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get validationPasswordRequired => 'Bitte gib dein Passwort ein.';

  @override
  String get showPassword => 'Passwort anzeigen';

  @override
  String get hidePassword => 'Passwort verbergen';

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
}
