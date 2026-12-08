import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/api_base_url.dart';

/// Sections of the web app's legal page (`/legal?section=…`).
enum LegalSection { agb, datenschutz, impressum }

/// Opens the web app's legal page in an in-app browser: one source for the texts, which the
/// legal side maintains on the web.
Future<void> openLegalPage(WidgetRef ref, LegalSection section) async {
  final base = ref.read(apiBaseUrlProvider);
  await launchUrl(Uri.parse('$base/legal?section=${section.name}'), mode: LaunchMode.inAppBrowserView);
}

/// The web app's About page (team, partners, social media): one source, like the legal texts.
Future<void> openAboutPage(WidgetRef ref) async {
  final base = ref.read(apiBaseUrlProvider);
  await launchUrl(Uri.parse('$base/about'), mode: LaunchMode.inAppBrowserView);
}
