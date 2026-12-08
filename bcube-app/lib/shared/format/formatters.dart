import 'package:intl/intl.dart';

import '../../app/language.dart';
import '../../l10n/app_localizations.dart';

/// `€ 15,00` (de_AT puts the sign first), `€15.00` in English.
String formatEuro(int cents) => NumberFormat.currency(locale: AppIntl.intlLocale, symbol: '€').format(cents / 100);

/// `3 Std.`, `45 Min.`, `1 Std. 30 Min.`
String formatDuration(AppLocalizations l10n, int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return [if (hours > 0) l10n.durationHours(hours), if (rest > 0 || hours == 0) l10n.durationMinutes(rest)].join(' ');
}

/// What a booking of [minutes] costs at [hourlyRateCents], rounded to the cent like the web app.
int priceCents(int hourlyRateCents, int minutes) => (hourlyRateCents * minutes / 60).round();
