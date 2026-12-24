# bcube app (Flutter)

> **Vorerst nicht in Verwendung.** KI-Agenten ändern hier nichts, auch nicht beim Nachziehen von
> Änderungen aus Web oder Backend (siehe [`AGENTS.md`](../AGENTS.md)).

The bcube mobile app for iOS and Android, with user and admin screens, in German. It replaced the
earlier SwiftUI app (`bcube-ios/`, removed; it is in the git history). The plan and the phases are in
[`docs/flutter-migration-strategy.md`](../docs/flutter-migration-strategy.md).

| | iOS | Android |
| --- | --- | --- |
| Release / Profile | `at.bcube.app`, "bcube" | `at.bcube.app`, "bcube" |
| Debug | `at.bcube.app.dev`, "bcube dev" | `at.bcube.app.dev`, "bcube dev" |

Debug and release builds can be installed side by side.

## Requirements

- [FVM](https://fvm.app) (`brew tap leoafarias/fvm && brew install fvm`). The Flutter version is pinned
  in `.fvmrc` (3.50.1); run `fvm install` once in `bcube-app/`, then prefix every command with `fvm`
  (`fvm flutter run`, `fvm dart run ...`). CI reads the same file. `pubspec.yaml` also refuses other
  Flutter minors, so a mismatch fails at `pub get` instead of later.
  - IDE: point the Flutter SDK path at `bcube-app/.fvm/flutter_sdk` (Android Studio: *Languages &
    Frameworks → Flutter*; VS Code: `"dart.flutterSdkPath": ".fvm/flutter_sdk"`).
  - To upgrade: `fvm use <version>`, update the `flutter:` constraint in `pubspec.yaml`, commit both.
- iOS: Xcode (full app, not only the Command Line Tools), then
  `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`
- Android: Android Studio (SDK + emulator)

## Configuration

Build-time values come from a JSON file passed with `--dart-define-from-file`. The real files are
git-ignored, as every `.env` in this repo is:

```bash
cp env/dev.example.json env/dev.json     # local development
cp env/prod.example.json env/prod.json   # store builds
```

| Key | Meaning |
| --- | --- |
| `BCUBE_ENV` | `dev` or `prod` |
| `API_BASE_URL` | Origin that serves `/api/...`. Empty means: dev uses `http://localhost:4200` (iOS simulator) or `http://10.0.2.2:4200` (Android emulator); prod uses `https://bcube.at` |
| `STRIPE_PUBLISHABLE_KEY` | Stripe publishable key (payments, phase 4) |
| `MAPBOX_TOKEN` | Mapbox public token (map, phase 5) |
| `APPLE_MERCHANT_ID` | Apple Pay merchant id (`merchant.at.bcube.app`); empty = no Apple Pay. Needs the Xcode capability, see `infra/README.md` 4.8 |

Only public values belong here: anything in the app can be read out of the binary.

**Real phone against the local stack:** start the stack so it listens on all interfaces
(`docker compose up` in the repo root), then in the app open
*Einstellungen → Serververbindung* (debug builds only) and enter e.g. `192.168.0.95:4200`.
Cleartext `http` is allowed only in debug builds on Android, and only for the local network on iOS.

## Run

```bash
fvm flutter pub get
fvm flutter run --dart-define-from-file=env/dev.json             # debug, dev stack
fvm flutter run --release --dart-define-from-file=env/prod.json  # release, bcube.at
```

**Google sign-in in development.** The app opens `<server>/oauth2/authorization/google?client=app`
in the system browser sheet; user-service sends the result back to `at.bcube.app://oauth-callback`
(`oauth.app-redirect-uri`). Google only accepts the redirect URI registered for the OAuth client,
which in dev is `http://localhost:4200/login/oauth2/code/google`, so the browser must reach the stack
as `localhost:4200`:

- iOS simulator: works as is.
- Android emulator: `adb reverse tcp:4200 tcp:4200`, then set *Serververbindung* to `localhost:4200`.
- Real phone: not possible against a laptop (Google rejects LAN addresses); test Google sign-in against
  a deployed environment. Email login works everywhere.

## Code generation

Generated files are committed, so a fresh clone runs without extra steps. Regenerate after
changing models (`@freezed`) or texts (`lib/l10n/app_de.arb`):

```bash
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter gen-l10n
```

CI (`.github/workflows/app.yml`) fails if the committed output is stale.

## Checks

```bash
fvm flutter analyze
fvm flutter test
fvm flutter test integration_test -d <device-id> --dart-define-from-file=env/dev.json  # on a device, see integration_test/README.md
tool/format.sh               # 120 columns; skips generated files (build_runner writes them at 80)
tool/check_admin_forbidden.sh  # local stack running: a USER token gets 403 on every admin call
```

## Icons and launch screen

Both come from `assets/images/brand_logo.jpg` (white cube on black). After changing the logo:

```bash
fvm dart run tool/brand_icons.dart              # assets/icon/*.png
fvm dart run flutter_launcher_icons             # config: flutter_launcher_icons.yaml
fvm dart run flutter_native_splash:create       # config: flutter_native_splash.yaml
```

The generators also rewrite `ios/Runner/Info.plist` and `project.pbxproj` (reformatting them,
dropping comments); revert those two with `git checkout` and keep the images.

## Release

Store builds use `env/prod.json` (copy of `env/prod.example.json` with the live Stripe key and
Mapbox token). Raise the build number for every upload: `version: 1.0.0+<build>` in `pubspec.yaml`,
or `--build-number` on the command line.

**Android (Play internal testing).** One-time: create the upload key and `android/key.properties`
(both stay out of git; keep a backup of the key, Play cannot replace it without support):

```bash
keytool -genkeypair -v -keystore ~/bcube-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
cat > android/key.properties <<'PROPS'
storeFile=/Users/<you>/bcube-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
PROPS
```

Then `fvm flutter build appbundle --dart-define-from-file=env/prod.json` and upload
`build/app/outputs/bundle/release/app-release.aab` in the Play Console (app `at.bcube.app`, Play App
Signing on) under *Testing → Internal testing*. Without `key.properties` the bundle build stops
instead of signing with the debug key.

**iOS (TestFlight).** One-time: an App Store Connect app with bundle ID `at.bcube.app`, and in Xcode
(`ios/Runner.xcworkspace`) *Runner → Signing & Capabilities* the team (automatic signing; commit
the resulting `DEVELOPMENT_TEAM`). Then:

```bash
fvm flutter build ipa --dart-define-from-file=env/prod.json
```

and upload `build/ios/ipa/*.ipa` with Apple's Transporter app (or `xcrun altool`). The export
compliance question is answered in `Info.plist` (HTTPS only). The App Store privacy answers must
match `ios/Runner/PrivacyInfo.xcprivacy`: name, email, phone, user ID and purchase history, linked
to the user, for app functionality, no tracking.

## Structure

```
lib/
├── main.dart                 bootstrap (time zones, de_AT formats, preferences)
├── app/                      MaterialApp, theme, routes + role redirect, tab definitions
├── core/
│   ├── config/               Env (dart-define) and base URL resolution incl. debug override
│   ├── network/              Dio client, {message, data} envelope, ApiException, auth interceptor
│   ├── session/              session restore/login/logout, secure storage
│   ├── models/               shared models (User)
│   ├── users/                /api/users
│   └── time/                 Europe/Vienna parsing and formatting
├── features/<feature>/       data (repositories) · presentation (screens)
├── shared/widgets/           bcube UI building blocks (card, buttons, headers, states)
└── l10n/app_de.arb           all UI texts (German only for now)
```

**Roles.** After login the router chooses the shell from the user's role:
users get *Cubes · Karte · Buchungen · Kalender · Einstellungen*, admins get
*Studios · Nutzer · Buchungen · Kalender · Einstellungen* under `/admin/...`. Each role stays in
its own shell. The backend enforces the roles on its own (`/api/admin/**` needs `ROLE_ADMIN`).

**Texts.** Widgets never hard-code strings. Errors show the backend's message when it sends one,
otherwise a generic German text for the kind of error (`core/network/api_error_text.dart`).

## Conventions for new features

Follow these so the phases stay consistent and nothing is written twice:

| Need | Use | Where |
| --- | --- | --- |
| Call an endpoint | a repository class + `Provider`, built on `ApiClient` (`get/post/put/delete` with a `decode` for `data`) | `features/<f>/data/` |
| Decode `data` | `Model.fromJson(asJsonMap(data))`, `asJsonList(data, Model.fromJson)`, `PageResponse.fromJson(data, Model.fromJson)` | `core/network/api_envelope.dart` |
| Load every page | `fetchAllPages((page, size) => repo.getPage(page: page, size: size))` (no hand-written loops) | same |
| Models | `@freezed` + `fromJson` | `features/<f>/domain/`, shared ones in `core/models/` |
| Screen state | `AsyncNotifier`, rendered with `AsyncValueView` (spinner / error card + retry / data) | `shared/widgets/async_value_view.dart` |
| Tab root screen | `TabPage(title: ..., child: ...)` | `shared/widgets/screens.dart` |
| Pushed screen | `DetailPage(title: ..., child: ...)` (back button header) | same |
| Screen outside the shells | `BcubeScaffold(body: ...)` | same |
| Error text | `error.describe(l10n)` (backend message first, then generic German text) | `core/network/api_error_text.dart` |
| Form validation | `Validators.email/phone/newPassword(l10n)`, `Validators.required(...)`, `Validators.matches(...)` | `shared/validation/validators.dart` |
| Form submit (loading + error) | `with SubmitState` on the screen's State, `runSubmit(() => ...)`, `FormErrorText(submitError)` | `shared/forms/submit_state.dart` |
| Form fields | `BcubeTextField`, `PasswordField`, `formGap` | `shared/forms/form_widgets.dart` |
| Feedback after navigating | `showAppMessage(ref, message)` (app-wide snackbar) | `app/app_messenger.dart` |
| Auth-style screen | `AuthFormLayout` (badge, card, footer, back button) | `features/auth/presentation/widgets/` |
| Dates / times | `ViennaTime` (never `DateTime.parse` + `.toLocal()`) | `core/time/vienna_time.dart` |
| A calendar day (`LocalDate`) | `CalendarDate` (`key` = `yyyy-MM-dd`, `bookingFormat` = `dd.MM.yyyy`, `atMinutes` = Vienna instant); never a `DateTime` at midnight | `core/time/calendar_date.dart` |
| "Now" in logic | `ref.read(clockProvider)()`, so tests can fix the time (`testOverrides(now: ...)`) | `core/time/clock.dart` |
| Money, durations | `formatEuro(cents)`, `formatDuration(l10n, minutes)`, `priceCents(rate, minutes)` | `shared/format/formatters.dart` |
| Month calendar | `MonthCalendar` (selection, disabled days, markers) - also for the calendar tabs | `shared/widgets/month_calendar.dart` |
| Studio images | `StudioImage(path: studio.thumbnailUrl)` (cached; relative URLs resolved by `apiUrlResolverProvider`) | `features/studios/presentation/widgets/` |
| Studio descriptions | `MarkdownText` (the web's subset: paragraphs, lists, bold, italic) | `shared/widgets/markdown_text.dart` |
| Paged list state | `NotifierProvider<PageIndex, int>(PageIndex.new)` + a `FutureProvider` watching it, `PaginationFooter` | `shared/paging/page_index.dart` |
| Take a payment | `paymentSheetProvider` (`PaymentSheet` interface; fake in tests: `FakePaymentSheet`) - never call `Stripe.instance` directly | `core/payments/payment_sheet.dart` |
| Share a file (PDF) | `invoiceSharerProvider` (`InvoiceSharer`; fake: `FakeInvoiceSharer`) | `features/payments/application/` |
| Free / taken booking times | `BookingAvailability` (pure Dart, tested) | `features/studios/domain/` |
| Can a booking be cancelled, refund %, show the access code | `BookingRules` (mirrors booking-service) | `features/bookings/domain/` |
| After booking or cancelling | `refreshBookings(ref)` (list, details, payment) | `features/bookings/application/` |
| Map tiles | `mapTileLayerProvider` (Mapbox with `MAPBOX_TOKEN`, else OpenStreetMap); widget tests replace it with an empty box | `features/map/application/` |
| Ask before an irreversible action | `showConfirmDialog(...)` | `shared/widgets/dialogs.dart` |
| Label/value rows in a summary | `DetailRow` | `shared/widgets/detail_row.dart` |
| Invoice download | `InvoiceButton(payment: ...)` | `features/payments/presentation/` |
| Colours, spacing, text | `BcubeColors`, `BcubeSpacing`, `BcubeRadius`, `BcubeTextStyles` (no inline colours) | `app/theme.dart` |
| UI texts | `lib/l10n/app_de.arb`, then `flutter gen-l10n` | |
| A new MaterialApp (e.g. in a widget test) | `localizationsDelegates: appLocalizationsDelegates`, `locale: appLocale` (not the generated `AppLocalizations.localizationsDelegates`) | `app/localization.dart` |
| A new tab | add it to `AppTab` (path, icon, label) and to `_screenFor` in `app/router.dart` | |
| A screen pushed in a tab | path helper in `AppRoutes` (e.g. `studioDetail(id)`), route in `_childRoutesFor` in `app/router.dart` | |
| Admin-only routes | under `/admin/...`; `resolveRedirect` keeps users out | `app/routes.dart` |

Tests: pure logic in `test/<layer>/`; repositories against `FakeHttpAdapter` + `fakeApiClient`
(`test/helpers/fake_http.dart`, answers per `"METHOD /path"` and records requests); whole-app flows with
`pumpApp` + `tapButton` (`test/helpers/pump_app.dart`) and the overrides/mocks in `test/helpers/fakes.dart`.

**Buttons and semantics.** `BcubePrimaryButton`/`BcubeSecondaryButton` are their own semantics
node (`container: true`); without it a screen reader announces the whole surrounding card as one
button. Find them in tests with `find.bySemanticsLabel(label)` / `tapButton`.

**Cards.** `BcubeCard` paints with `Material`, so `ListTile`s and ink effects work inside it; do not
wrap list content in another coloured `DecoratedBox`.
