import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'routes.dart';

/// Every bottom-navigation tab of both shells, in display order.
enum AppTab {
  studios(AppRoutes.studios, Icons.grid_view_rounded),
  map(AppRoutes.map, Icons.map_rounded),
  bookings(AppRoutes.bookings, Icons.checklist_rounded),
  calendar(AppRoutes.calendar, Icons.calendar_month_rounded),
  settings(AppRoutes.settings, Icons.settings_rounded),

  adminStudios(AppRoutes.adminStudios, Icons.apartment_rounded),
  adminUsers(AppRoutes.adminUsers, Icons.group_rounded),
  adminBookings(AppRoutes.adminBookings, Icons.checklist_rounded),
  adminCalendar(AppRoutes.adminCalendar, Icons.calendar_month_rounded),
  adminSettings(AppRoutes.adminSettings, Icons.settings_rounded);

  const AppTab(this.path, this.icon);

  final String path;
  final IconData icon;

  static const userTabs = [studios, map, bookings, calendar, settings];
  static const adminTabs = [adminStudios, adminUsers, adminBookings, adminCalendar, adminSettings];

  String label(AppLocalizations l10n) => switch (this) {
    studios => l10n.tabStudios,
    map => l10n.tabMap,
    bookings || adminBookings => l10n.tabBookings,
    calendar || adminCalendar => l10n.tabCalendar,
    settings || adminSettings => l10n.tabSettings,
    adminStudios => l10n.tabAdminStudios,
    adminUsers => l10n.tabUsers,
  };
}
