/// Build-time configuration, passed with `--dart-define-from-file=env/<name>.json`.
///
/// The keys mirror bcube-web's `environment.ts`: only public values belong here (Stripe
/// publishable key, Mapbox public token); every secret stays on the server.
enum AppEnvironment { dev, prod }

abstract final class Env {
  static const String _name = String.fromEnvironment('BCUBE_ENV', defaultValue: 'dev');

  /// Origin that serves `/api/...` (the web app's origin, as in production). Empty means
  /// "use the default for this environment and platform" (see `apiBaseUrlProvider`).
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String stripePublishableKey = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');

  static const String mapboxToken = String.fromEnvironment('MAPBOX_TOKEN');

  static AppEnvironment get environment => _name == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;

  static const String prodBaseUrl = 'https://bcube.at';
}
