# Strategy: Rebuild `bcube-ios` as a Flutter app

Status: phases 1–4 done and tested on simulator/emulator; phase 5 done, tested on the Android emulator and iOS simulator · 2026-12-06

## Progress

| Phase | State | Notes |
| --- | --- | --- |
| 1 Foundation | Done; verified on simulator/emulator | `bcube-app/` created with Flutter 3.50. Done: env/base URL, Dio client, session restore/login/logout, both role shells, theme and shared widgets, German l10n, CI workflow. 56 tests, analyzer clean. Runs on the iOS simulator and the Android emulator (verified 2026-12-05) |
| 2 Auth | Done; verified on simulator/emulator | Register (with AGB), password reset (email → 6-digit code with paste/autofill → new password with the reset token), Google sign-in via the backend flow (`?client=app` → `at.bcube.app://oauth-callback`, user-service change + 7 unit tests), mandatory complete-profile after Google, success/error messages from the backend. Flutter version pinned with FVM (`.fvmrc`, 3.50.1). 92 app tests. Verified natively 2026-12-05: on-device flow (`integration_test/`) passes on the iOS 26 simulator (iPhone 17 Pro) and the Android 17 emulator against the local stack; release APK starts standalone. Root screens (splash/login/shells) now fade instead of sliding in. Open: Google round trip (needs `GOOGLE_CLIENT_SECRET` locally), reset code by mail (needs `SPRING_MAIL_*`), a real phone |
| 3 Studios & booking | Done; tested on simulator/emulator | Paged studio list (cached thumbnails, price), detail with swipeable gallery + full-screen zoom, Markdown description, month calendar with taken days, quarter-hour picker that only offers free times, checkout with price, `POST /api/bookings` (now incl. `smartlockID`, which the iOS app never sent). Availability rules ported to pure Dart (`BookingAvailability`, DST-safe, 10 tests); suggestion = longest free range up to 3 h nearest noon (iOS/web: fixed 12:00–15:00). A booking that needs payment is shown as such and discarded on leave until phase 4 adds the card step. On-device booking test passes on both platforms against the real stack (booking created PENDING with a Stripe secret, then cancelled). Also fixed: buttons merged their card's text into one screen-reader node; "Einstellungen" tab label wrapped. Note: `/api/studios/page` still sends every image as base64 (~120 KB per studio) although the app only uses the URLs - worth a lighter list DTO in studio-service |
| 4 Payments | Done; card payment verified on Android emulator | Stripe PaymentSheet (`flutter_stripe`, lazily initialised; dark/orange appearance) after booking; card check via SetupIntent when a voucher covers everything (`confirm-card-verification`); confirmation polled 2 s / 15 s like the web; unpaid bookings can be paid again or discarded (also on back). Vouchers: own vouchers as chips + code field (`validate`, `my-available`); the welcome voucher itself is granted by user-service on registration. Pay button reads "Zahlungspflichtig buchen" with the cancellation/refund rule; refunds are done by booking-service on storno. Payment history (Einstellungen → Zahlungen) with invoice PDF → share sheet. Verified on the emulator against Stripe test mode: card 4242 paid, webhook confirmed, partial welcome voucher. Not run on a device: full-cover card check (widget-tested) and iOS (the Stripe Swift package download stalled). Local payments need the webhook forwarded, see bcube-app/integration_test/README.md |
| 5 Bookings, calendar, map, profile | Done; verified on Android emulator and iOS simulator (paid flows only on Android: Stripe's native sheet is driven from the host there) | Map tab: `flutter_map` with the web's Mapbox style (streets-v12 raster tiles, `MAPBOX_TOKEN`; OpenStreetMap without a token), a marker per cube with coordinates, carousel at the bottom; swiping flies to the cube, tapping a marker selects its card, tapping a card opens the cube in the Cubes tab. Calendar tab: month grid with the days of confirmed and done bookings marked (as on the web; all pages loaded), the month's bookings below, or one day's after tapping it (tap again → month); details open inside the calendar tab. Bookings tab: the user's bookings (latest appointment first, paged; a deleted cube shows as "Cube gelöscht"), details with copyable smart-lock code (confirmed/done only), address, amount and payment status with invoice, cancellation until the start with the refund the backend will give (100 % from 24 h before, else 50 %, same whole-hour rule as `refundIfPaid`). After booking, the checkout reloads the list. Device test: paid booking listed, code and payment shown, cancelled → payment REFUNDED. Profile (settings → "Profil bearbeiten", both shells): name, email, phone; Google accounts only the phone (as the backend); an email change signs the user out, because the session token names the old address and user-service looks users up by it; delete account with confirmation (the backend's reason when bookings are open). Settings: legal links (web legal page in an in-app browser). Device test: profile saved, account deleted in user-db. Bookings list: cube filter chips (only with more than one cube; `studioId` on `/api/bookings/user/{id}`). Password change while signed in (profile → "Passwort ändern", not for Google accounts): the reset flow (code to the own email, new password) on one screen; the session stays valid. iOS simulator: empty bookings/calendar, map with Mapbox tiles and card → cube, profile saved, account deleted |
| 6 Admin | Done; verified on Android emulator | Backend changes for the app (with tests): **refunds** add up and are capped at what was paid, only for paid payments, under a row lock and with a Stripe idempotency key; the public refund endpoint is admin-only (before, any user could refund their own booking without cancelling) and booking-service's storno refunds through `/internal/payments` with the internal key. **Studios**: optional `latitude`/`longitude` (a hand-placed pin; the address is geocoded again only when it changed) and `isActive` on update; inactive cubes are hidden from the public list and map, booking-service refuses new bookings for them, admins list all via `GET /api/admin/studios/page` (the web admin list uses it too). **Bookings** take the smartlock from the cube, not from the request (a client could ask for another cube's lock). Device test: pay, admin refunds 50 %, cancel refunds the rest (REFUNDED 45/45 €), cube switched off (public list empty) and on, pin moved. Studios: the admin "Cubes" tab lists cubes with "Neuer Cube"; create/edit form with gallery editor (photo library via `image_picker`, scaled on the device to studio-service's 1600 px, add up to 5, remove, move forward; the first is the thumbnail); an unchanged gallery is not sent, a changed one is sent whole with stored images downloaded so studio-service keeps them by hash; delete with the warning that bookings are cancelled and refunded. Device test: create (address geocoded to 48.19678, 16.33906), reorder images and save, delete, against the real stack (only the picker replaced by generated images). 403 check: `tool/check_admin_forbidden.sh` registers a throwaway USER, gets 403 on all 13 admin calls the app makes (also promoting itself), deletes the account. Vouchers (admin settings): list with discount, limits, expiry and state; create (percent, amount or free hours, one value per type, checked in the form because the backend stores whatever it gets); deactivate. Payments: a user's history from the user screen (`GET /api/payments/user/{id}`, self or admin). Admin refund in the booking details: 25/50/75/100 % of what was paid without cancelling (`POST /api/payments/{bookingId}/refund`, admin-only, refunds add up and are capped, see the backend changes above). Users tab: paged accounts (role, Google tag); edit name, email, phone and role, delete (the backend's reason when bookings are open). The admin's own account is locked here (role and delete) with a link to the profile, as the backend does not stop admins from demoting or deleting themselves. Bookings tab (admin): everyone's bookings via `GET /api/bookings`, customer name on each card, filters for user (searchable picker over `/api/admin/users/filters`) and cube, reset; details with the customer's data (web: "Kundendaten"); cancel. Calendar (admin): everyone's confirmed and done bookings. Checked: user-service reads `isAdmin` (not `admin`) in `AdminUpdateUserRequest` with Spring's mapper. Device test: a fresh account promoted to ADMIN in the local user-db, then signed in again (no seeded password needed). |
| 7 Hardening & release | In progress: icons, launch screen, privacy manifest, accessibility, release signing, web/app parity done, `bcube-ios/` removed; store uploads open (waiting for the Apple account) | `test/app/accessibility_test.dart` checks the main screens (tap targets, labels, contrast; overflow at 200 % text); fixes: one semantics node per button, red text at WCAG AA, stacked layouts at large text. Device tests pass on Android and iOS (the booking test stops at the summary on a paid cube, because Stripe's sheet is native). Store uploads need the upload key, the Apple team and the store app records: steps in `bcube-app/README.md`, "Release". `bcube-ios/` removed 2026-12-06 (it stays in the git history). **Rules from the backend** instead of constants in the clients: `GET /api/bookings/rules` (slot grid, preselected range, booking window, refund rule; booking-service also enforces grid and window now) and `GET /api/studios/rules` (image count), read by the app and the web. **Parity**: guests browse the app like the web (cubes, details with free times, map; booking, bookings and calendar ask to sign in and come back afterwards); admins have their own payment history in the app; the web admin got vouchers, the partial refund, a customer's payments, the map pin, the "Buchbar" switch and the inactive tag. The geocoder's User-Agent no longer carries a personal address (`GEOCODING_USER_AGENT`) |

Deviation from §3: the `.dev` app ID comes from the **build mode** (debug → `at.bcube.app.dev`), not from separate flavors. Which backend a build talks to comes from the `env/*.json` file. This avoids custom Xcode schemes and gives the same result.


## 1. Where we start

`bcube-ios` is a SwiftUI app of about 4,900 lines. It covers only the **USER** side:

| Area | What exists in iOS | Notes |
| --- | --- | --- |
| Auth | Login, register, password reset (email → 6-digit code → new password) | No Google sign-in, no "complete profile" step |
| Studios | Paged list, detail page, month calendar + slot picker, booking | Slot/overlap logic lives in `StudiosViewModels.swift` (330 lines) |
| Map | MapKit markers + a card carousel | The web app uses Mapbox |
| Bookings | Paged list with filters, details with the access code, cancel | |
| Calendar | Month view with booking days marked | |
| Profile | Edit profile, logout, dev server host/port override | The payment entry point is a placeholder |
| Core | `NetworkService` (envelope `{message, data}`, German error texts), Keychain token, Vienna date helpers | Hard-coded LAN hosts, plain `http`, ATS disabled |

**Gaps compared with the web app and backend:** Stripe payments (`/api/payments/intents`, card verification, vouchers, payment history, invoices), Google sign-in, complete-profile, "My Cube", delete account (`DELETE /api/users/me`), the legal page, and studio images through `/api/studios/{id}/images/{position}`. iOS still uses the inline `imageBase64`.

So this is a **rewrite, not a port**. The rewrite reaches parity with the *current* web app, user and admin flows, not with the old iOS app.

## 2. Goals and non-goals

**Goals**
- One codebase for **iOS and Android**, shipped to TestFlight and Play internal testing. About 100 users, so release tooling stays minimal.
- App ID **`at.bcube.app`** on both platforms: iOS bundle ID and Android `applicationId`/namespace. The old `test.bcube-ios` is dropped.
- Feature parity with the web app's **user and admin dashboards**, including payments.
- **German only** for now. All texts still go through `gen-l10n` (`app_de.arb`), so English can be added later without touching the screens.
- Production-ready: HTTPS against `https://bcube.at`, no hard-coded hosts, secure token storage.
- Domain logic (slots, dates, pricing display) covered by unit tests.

**Non-goals (for v1)**
- Flutter Web or desktop: Angular already covers the web.
- Offline mode: the app reads cached data at most.
- More languages: German only, as above.

## 3. Target architecture

New top-level folder **`bcube-app/`**, next to `bcube-web` and `bcube-services`. `bcube-ios/` stays untouched until the cut-over (phase 6).

```
bcube-app/
├── lib/
│   ├── main.dart                 # bootstrap, flavors
│   ├── app/                      # MaterialApp.router, go_router config, theme
│   ├── core/
│   │   ├── config/               # Env (base URL, Stripe pk, Mapbox token) via --dart-define-from-file
│   │   ├── network/              # Dio client, auth interceptor, ApiEnvelope<T>, PageResponse<T>, ApiException
│   │   ├── storage/              # flutter_secure_storage token + cached user
│   │   ├── time/                 # Europe/Vienna helpers (port of Date+bcube.swift)
│   │   └── l10n/                 # ARB files (de first, en optional)
│   ├── features/
│   │   ├── auth/       {data, domain, presentation}
│   │   ├── studios/    …
│   │   ├── map/
│   │   ├── bookings/
│   │   ├── calendar/
│   │   ├── payments/
│   │   ├── profile/
│   │   └── admin/                # studios CRUD, users, all bookings, vouchers
│   │       ├── studios/  users/  bookings/  vouchers/
│   └── shared/widgets/           # port of BcubeComponents.swift (panels, buttons, chips…)
├── test/  integration_test/
└── env/dev.json  env/prod.json   # git-ignored, plus env/*.example.json
```

Every feature has the same three layers. `data` holds the API client and DTOs, `domain` holds pure Dart models and logic, and `presentation` holds widgets and controllers. The SwiftUI `ObservableObject` view models map one-to-one onto Riverpod `Notifier`s, so the existing structure carries over.

### Roles and navigation

The app has two shells, chosen after login from the user's `role`, as the web app does with `user-dashboard` and `admin-dashboard`:

| Shell | Tabs |
| --- | --- |
| **User** | Cubes · Karte · Buchungen · Kalender · Einstellungen (My Cube, payment history and legal are reached from these tabs) |
| **Admin** | Studios · Nutzer · Buchungen · Kalender · Einstellungen (vouchers and payment history are reached from these tabs) |

- A go_router `redirect` keeps admins out of user-only routes and users out of `/admin/**`. The backend still enforces `ROLE_ADMIN` on `/api/admin/**`, so the app check is only for the UX.
- Studio details, booking details and payment history are shared screens. The admin version adds actions such as edit, delete or seeing all users' data.
- Admin screens are list-heavy, so on tablets they use a list/detail split view (`LayoutBuilder` breakpoint). Phones get the normal push navigation.

### Package choices (one recommendation each)

| Concern | Package | Why |
| --- | --- | --- |
| State / DI | `flutter_riverpod` (+ `riverpod_generator`) | Testable, no BuildContext needed, maps onto the current view models |
| Routing | `go_router` | `StatefulShellRoute` gives the 5 tabs with their own stacks (like `TabView` + `NavigationStack`); auth redirect guard; deep links for OAuth |
| HTTP | `dio` | Interceptors for the bearer token, 401 → logout, error-envelope parsing |
| Models | `freezed` + `json_serializable` | Immutable models; custom converters for `role`/`isAdmin` like `User.init(from:)` |
| Token storage | `flutter_secure_storage` | Keychain on iOS, Keystore on Android |
| Map | `flutter_map` + Mapbox tiles | Pure Dart, reuses the web's Mapbox token and style; no native SDK setup |
| Calendar | `table_calendar` | Month grid with markers for both the booking picker and the calendar tab |
| Images | `cached_network_image` | `/api/studios/{id}/images/{n}` is public GET |
| Payments | `flutter_stripe` (PaymentSheet) | Works with the existing `clientSecret` from `/api/payments/intents`, including the card-verification-only case |
| Google sign-in | `flutter_web_auth_2` | Reuses the backend's browser OAuth flow (see §5) |
| Studio images (admin) | `image_picker` + `flutter_image_compress` | Pick or take photos for create/update studio; compress before sending, since the JSON body carries the images |
| Invoice download | `path_provider` + `share_plus` | Save the PDF from `/api/payments/{id}/invoice` and open the share sheet |
| Time zone | `timezone` | Correct Europe/Vienna handling, as the Swift helpers do |
| Tests | `mocktail`, `integration_test` | |

## 4. Porting rules

1. **API contract first.** The backend is the source of truth, not the Swift models. Generate or hand-write DTOs from the controllers and the web's `models/` folder. Check them with JSON fixtures recorded from the dev stack.
2. **Move logic out of views.** Slot generation, overlap checks (`MinuteRange.overlaps`), validation messages and month selection become pure Dart functions in `domain/`, each with unit tests before any UI is built.
3. **No dev hacks in prod.** Replace the candidate-host fallback loop and `NSAllowsArbitraryLoads` with flavors:
   - `dev`: `http://localhost:4200` on the iOS simulator, `http://10.0.2.2:4200` on the Android emulator, and a LAN IP override only in debug builds (the Settings screen keeps it behind `kDebugMode`).
   - `prod`: `https://bcube.at`, with cleartext traffic disabled.
4. **Same UX language.** All texts are German and live in `app_de.arb`. Widgets never contain hard-coded strings, even though German is the only language for now. The backend error message (already German) is still preferred over the generic text (as in `NetworkService.parsedBackendErrorMessage`). Theme tokens from `BcubeTheme.swift` (accent `#FFA722`, dark gradient, radii 18/24/30, spacing 8–32) become a `ThemeData` + `ThemeExtension`.
5. **Platform feel.** Use Material 3 with the bcube dark theme on both platforms. Use adaptive widgets (`.adaptive` constructors, Cupertino date/time pickers on iOS) only where users would notice.

## 5. Backend changes needed

| Change | Why | Size |
| --- | --- | --- |
| OAuth success handler: allow an app redirect (e.g. `at.bcube.app://oauth-callback#token=…`) when the flow was started with `?client=app`, validated against an allow-list | `OAuth2LoginSuccessHandler` always redirects to `frontendUrl/auth/oauth-callback` | Small |
| Universal Link / App Link files (`apple-app-site-association`, `assetlinks.json`) served by the web nginx | Safer than a custom scheme for the OAuth callback; optional for v1 | Small |
| Confirm that the Stripe intent response carries everything PaymentSheet needs (`clientSecret`, amount, publishable key from config) | PaymentSheet needs only the client secret; add an ephemeral key only if saved cards are wanted | Check only |
| CORS: none | Native apps do not send CORS preflights | – |

## 6. Phases

Each phase ends with a demo build on a real iPhone **and** an Android device.

| # | Phase | Contents | Exit criteria |
| --- | --- | --- | --- |
| 0 | **Inventory & contract** (½ wk) | List every endpoint the user app calls; record JSON fixtures; screenshot every iOS and web user screen as the UX reference | Fixture set checked in; screen list agreed |
| 1 | **Foundation** (1 wk) | `flutter create --org at.bcube --project-name app --platforms ios,android bcube-app`, giving `at.bcube.app` on iOS and Android (dev flavor gets the suffix `.dev` so both can be installed side by side); flavors/env; theme + shared widgets; Dio client + envelope/error mapping; secure storage; go_router with user **and** admin shells and the role redirect; l10n (`de` only); CI (`flutter analyze`, `flutter test`) | Empty tabs of both shells run on both platforms against the dev stack |
| 2 | **Auth** (1 wk) | Login, register, reset (email → code input with paste support → new password), session restore (`GET /api/users/{id}`), logout, 401 handling; Google sign-in + complete-profile | All auth flows work; token survives a restart |
| 3 | **Studios & booking** (1.5 wk) | List (paged + filters), detail with image gallery, booking calendar using `/api/bookings/studio/{id}/slots`, slot picker, create booking; ported domain logic with tests | Booking created end-to-end; slot tests green |
| 4 | **Payments** (1 wk) | Payment step after booking (PaymentSheet, card verification, vouchers: welcome grant / validate / available), payment history, invoice download/share, refund on cancel | Stripe test-mode payment + refund work on both platforms |
| 5 | **Bookings, calendar, map, profile** (1.5 wk) | Booking list + details (access code), cancel; calendar tab; map with markers + card carousel; My Cube; profile edit, delete account, legal | Feature parity checklist (§7) fully ticked |
| 6 | **Admin** (1.5 wk) | Studios: list, create/update with image picker and map-pin/coordinates, delete (and its bookings via `DELETE /api/bookings/studio/{id}`). Users: paged list with filters (`/api/admin/users`, `/filters`), edit incl. role, delete. Bookings: all bookings via admin `GET /api/bookings` with filters, details, cancel. Calendar across all bookings. Vouchers: create + list (`/api/admin/payments/vouchers`). Payment history of all users | Admin parity checklist (§7) ticked; a USER token gets 403 on every admin call (checked in tests) |
| 7 | **Hardening & release** (1 wk) | Integration tests for the main flows; accessibility (dynamic type, semantics); app icons/splash (`flutter_launcher_icons`, `flutter_native_splash`) from `BrandLogo`; privacy manifest; TestFlight + Play internal track; delete `bcube-ios/` and update the root README | Store test builds out; old app removed |

About **9–10 weeks** for one developer part-time-to-full-time. Phases 3–6 can overlap once phase 2 is done. Admin (phase 6) reuses the list, detail and calendar widgets from phases 3 and 5, so it is cheaper than its size suggests.

## 7. Parity checklist

- [x] Login / register / logout / session restore
- [x] Password reset: email → code → new password
- [x] Google sign-in + complete profile
- [x] Studio list with paging (neither the web nor iOS has list filters; `/api/studios/filters` feeds the booking filters in phase 5)
- [x] Studio detail with images
- [x] Booking: date, start/end slot, conflict validation, create
- [x] Payment step (PaymentSheet, card verification, vouchers)
- [x] Booking list with filters + paging; details with access code; cancel (+ refund)
- [x] Calendar month view with booking markers + day list
- [x] Map with markers, carousel, jump to studio
- [x] My Cube — nothing to port: the web shows a "Kommt bald" placeholder, iOS has none
- [x] Profile edit, delete account, payment history, invoices, legal (legal: the web page in an in-app browser, one source for the texts)
- [ ] German texts; backend error messages shown
- [x] Dev server override (debug only)

**Admin**
- [x] Role-based shell + route guard (`test/app/redirect_test.dart`; the backend refuses USER tokens on every admin call, `tool/check_admin_forbidden.sh`)
- [x] Studios: list (inactive ones included, tagged), create, update (exactly 5 images, address, map pin, active flag), delete (cancels and refunds its bookings)
- [x] Users: paged list, edit (incl. role), delete (the backend offers no user filters; the web only sorts the page)
- [x] All bookings: list with filters, details, cancel
- [x] Calendar across all bookings
- [x] Vouchers: create, list, deactivate (app: admin settings; web: "Gutscheine")
- [x] Payment history per user (app: admin user screen; web: users list; payment-service has no list across all users). Refunds: cancelling (storno rules) or an admin refund of 25/50/75/100 % without cancelling (app and web)

**Web and app match** (checked 2026-12-06): guests, booking, payments, bookings, calendar, map, profile, admin studios (pin, Buchbar), users, bookings, vouchers, refunds, payment histories. Differences left on purpose: the web reorders images by drag and drop, the app moves an image forward; "Mein Cube" is a "Kommt bald" placeholder on the web and not in the app; the web admin menu has a "Schlösser" entry without a page.

## 8. Testing strategy

- **Unit:** domain logic (slots, overlaps, Vienna date parsing/formatting, `User` role decoding, error-envelope parsing) using the phase-0 fixtures. This is where the ported Swift logic most likely breaks, so it gets the most tests.
- **Widget:** each screen in its loading, empty, error and data states, with Riverpod overrides.
- **Integration:** login → book → pay (Stripe test mode) → cancel, against the local docker-compose stack. Run it before each store build, not on every CI run.
- **CI:** a GitHub Actions job on `bcube-app/**` runs analyze, test and `flutter build apk --debug`. An iOS build in CI is optional; build locally for TestFlight at this scale.

## 9. Risks

| Risk | Mitigation |
| --- | --- |
| Date/time-zone bugs when porting `Date+bcube.swift` (backend strings vs Europe/Vienna) | Port it first with table-driven tests, using values taken from the Swift behaviour |
| The OAuth redirect into a native app is fiddly | Do it after email login works; keep the backend change behind an allow-list; fall back to email login |
| Stripe SDK native setup (iOS min version, Android `FlutterFragmentActivity`, theme) | Spike it in phase 1 before building the UI |
| Mapbox token exposed in the app | Use a URL-restricted / scoped public token, as on the web |
| Admin screens make the app much bigger | Build them on the shared list/detail/calendar widgets; admin comes after the user flows, so a user-only release stays possible if time runs short |
| Large studio images in the JSON body | Compress on the device before upload; check the backend's request size limit and the Ingress `proxy-body-size` |
| Changing the app ID later breaks store listings and the keychain | Fix `at.bcube.app` in phase 1, before the first TestFlight/Play upload |

## 10. Decisions

| Decision | Result |
| --- | --- |
| App ID | `at.bcube.app` on iOS and Android (dev flavor: `at.bcube.app.dev`) |
| Platforms | iOS and Android in v1 |
| Admin screens | In v1 (phase 6) |
| Languages | German only for now; texts stay in ARB files so English can be added later |

## 11. Next feature concepts

The wishes, as written down:

1. When starting a booking, the user selects "everything fine" OR "incident + picture upload". Incidents land in an extra tab in the admin dashboard, plus a notification by mail.
2. When finishing the session, the user checks out (a button or similar).
3. Notifications/reminders: last 30 min, last 15 min, last 5 min or similar.

**Status (2026-12-07): all three are built** in booking-service, user-service, the app and the web, with the same rules everywhere. Every number comes from `GET /api/bookings/rules` (`bcube.booking.rules.*`), so the clients have no constants.

### Decisions

- **The door code appears only after the check-in** (Option B). booking-service returns `accessCode` to the customer only once `checked_in_at` is set; admins always see it. Confirmation and reminder mails no longer contain the code.
- **Incident mails** go to `INCIDENT_NOTIFY_EMAILS` (user-service, comma-separated); if it is empty, every admin gets them.
- **Leaving early changes nothing:** no refund, the code is not revoked and the slot is not freed. A checked-in booking can no longer be cancelled.
- **Reminders** before the start and before the end, as phone notifications; the mail 24 h before the start stays as it was.

### 11.1 Reminders

- **App:** `flutter_local_notifications`.
  - One notification `reminderMinutesBeforeStart` (60) before the start, which also says when the check-in opens; none once checked in.
  - One per `reminderMinutesBeforeEnd` (30, 15, 5) before the end; none after the check-out.
  - Rescheduled whenever the customer's bookings reload (booking, storno, check-in, check-out, app start). IDs are `bookingId * 10 + index`, capped at 60 because iOS allows 64 pending.
  - The permission is asked the first time there is something to remind of. Einstellungen > Erinnerungen turns it off. Tapping a reminder opens the booking. Admins get none.
- **Android:** uses exact alarms when the system allows them (`SCHEDULE_EXACT_ALARM`; Android 14+ asks the user), otherwise inexact ones (a few minutes late possible). Needs compileSdk 37 and core library desugaring.
- **Mail:** `BookingReminderService` already sent `booking-reminder` 24 h before the start (`emailReminderHoursBeforeStart`; an earlier version of this section wrongly said nothing called it). Its text now says that the code comes with the check-in.
- **Web:** no browser notifications; web-only users get the mail.

### 11.2 Check-in with a condition report

- **Window:** from `checkInOpensMinutesBefore` (15) before the start until the end; the booking details show "Einchecken ab HH:mm" before that.
- **Report:** "Alles in Ordnung", or "Problem melden" with a required description and up to `incidentMaxImages` (3) photos. Photos are scaled to 1600 px JPEG (in the app by the camera/library picker, on the web with a canvas) and sent as base64. The backend accepts JPEG/PNG up to 5 MB each.
- **booking-service** (Flyway V2: `bookings.checked_in_at` / `checked_out_at`, tables `incidents` and `incident_images`):
  - `POST /api/bookings/{id}/check-in` `{ condition: OK | ISSUE, description?, images? }`: owner only, once (409 afterwards), inside the window.
  - An `ISSUE` creates an incident. After the commit, user-service's `POST /internal/notifications/incident-reported` mails it (template `incident-reported`, linking `/admin-dashboard/incidents/{id}`; photos stay out of the mail).
- **Admin** (`/api/bookings/incidents`, ROLE_ADMIN; under `/api/bookings` so the existing proxy and ingress routes cover it):
  - list with status filter (newest first), details, `PATCH { status, adminNote }`, and `unresolved-count`;
  - the details include the photos as data URLs and the previous booking of the same cube.
- **Admin UI:**
  - Web: "Meldungen" in the menu with the open count, the list, and details at `/admin-dashboard/incidents/:id`.
  - App: Einstellungen > Meldungen with the same list and details.

### 11.3 Check-out

- "Auschecken" in the booking details while checked in, until `checkOutGraceMinutes` (60) after the end, with the same condition report (phase `CHECK_OUT`). It sets `checked_out_at` and the status `DONE`.
- Forgotten check-outs: the scheduler still marks bookings `DONE` at the end. The booking details (customer and admin) show the check-in and check-out times, and the incident details show whether the previous customer checked out.

### 11.4 Booking and payment rules (2026-12-07)

After an end-to-end review of the flows. Every number is a `bcube.booking.rules.*` value from `GET /api/bookings/rules`.

- **Cut-off:** a booking must start at least `bookingLeadMinutes` (60) from now. The backend refuses earlier starts; the app and web pickers don't offer them.
- **Break:** `breakMinutes` (15) stay free before and after every booking of a cube. 10:00–12:00 blocks 09:45–12:15, so the next booking can start at 12:15. The pickers and the customer calendar show the blocked times with the breaks, plus a note. The admin calendar shows the real booking times.
- **Payment hold:** an unpaid booking (`PENDING`) holds its time for `paymentHoldMinutes` (15).
  - When the hold runs out, `UnpaidBookingExpiryService` (every minute) sets the booking to `FAILED`.
  - payment-service's `POST /internal/payments/{bookingId}/cancel` then cancels the Stripe intent and gives the voucher back (a welcome voucher is granted again, an entered code counts as unused). The payment becomes `CANCELLED`.
  - Leaving the payment step does the same: no cancellation mail, and it doesn't count against the IP limit.
- **Declined card:** `payment_intent.payment_failed` changes nothing, so the customer can try another card within the hold.
- **Late payment:** a payment that succeeds when the booking no longer waits for it (expired, cancelled, or no door code possible) is refunded in full.
  - `PATCH /internal/bookings/{id}/payment-status` answers `{confirmed}`; with `false`, payment-service refunds and sends the refund mail.
  - With the cut-off and the hold, the payment is normally complete at least 45 minutes before the start.
- **Double booking:** new bookings of one cube are serialised with a Postgres advisory lock (`pg_advisory_xact_lock(studioId)`) until the commit.
- **Storno by an admin** of someone else's booking: 100 % refund, not counted against the admin's IP. Cancelled or failed bookings can't be cancelled again.
- **Deleting a cube** cancels its open bookings: unpaid ones stop their payment; paid ones lose the code, are refunded in full and the customer gets a mail. Past bookings and their incidents stay as history ("Cube gelöscht").
- **Accounts:** `/api/users/me` and `/api/users/{id}` identify the caller by the token's `userId`, not its email, so an email change no longer breaks the session. An email address already in use gives 409. Google accounts get the welcome voucher when they complete their profile (first phone number).
- **Fixed on the side:**
  - payment-service Flyway V2 adds `REQUIRES_CARD_VERIFICATION` and `CANCELLED` to the payment status check. Without it, every welcome-voucher card check failed on a fresh database.
  - A refused card check no longer rolls back its own outcome.
  - A failed confirmation mail no longer undoes a confirmed booking.
- **Known limit:** a removed admin role or a deleted account keeps working until the access token expires (`jwt.expiration`, now 15 min, see §11.5).

### 11.5 Security and billing fixes (2026-12-07, second review)

- **Payment intents are internal:** `POST /internal/payments/intents` (X-Internal-Key), called only by booking-service with the price from the cube. The old public `POST /api/payments/intents` let a customer send their own price. There is at most one payment per booking.
- **Card check:** a welcome-voucher booking is only confirmed when Stripe reports the SetupIntent as `succeeded` (e.g. not when 3-D Secure failed).
- **Door codes are revoked in Nuki:**
  - A storno, a deleted cube or a new code for the booking marks the old code as revoked (`revoke_requested_at`), and access-service deletes it from the lock straight away.
  - If Nuki doesn't answer, `NukiCleanupService` retries every 5 minutes (`nuki.cleanup.delay-ms`). It also removes codes whose validity has ended, so the keypad doesn't fill up. "Not found" from Nuki (lock or code gone) counts as removed. After 7 days of failures a code is given up (`nuki_removal_given_up_at`) with one ERROR in the log: check that lock in the Nuki app.
  - A new code goes into the lock before the old one is removed: if adding it fails, nothing changes and the old code still works.
  - Each code has its own name in Nuki (`Booking {bookingId}/{codeId}`), so removing an old code never hits its replacement. Codes created before this change still carry `Booking {bookingId}` and are removed under that name.
- **Another smartlock for a cube:** changing a cube's `smartlockId` first moves its open bookings to the new lock (`PATCH /api/bookings/studio/{id}/smartlock`, admin). Paid bookings get a new code on the new lock, valid from the booking start (a running booking: from now); the old code is revoked. If the move fails, the cube keeps its old lock.
- **Code validity:** booking details carry `accessCodeValidFrom` / `accessCodeValidUntil` from access-service. App and web show "Gültig von … bis …" under the code.
- **Visitor IP behind the Hetzner LB:**
  - The LB passes the visitor's IP via PROXY protocol (`load-balancer.hetzner.cloud/uses-proxyprotocol`). Traefik accepts it only from the private network 10.0.0.0/16 (`infra/k8s/cluster/traefik-values.yaml`).
  - booking-service takes the last `X-Forwarded-For` entry, the one our own proxy added. Earlier entries are set by the visitor and could be anything.
  - **After a re-install of Traefik, check that bookings still log real visitor IPs.**
- **Linking Google to an email account:** the first Google login to an existing email account replaces its password with a random one and ends all its sessions. Registration doesn't verify the address, so whoever set that password may not be the owner. The owner can set a password again via "Passwort vergessen".
- **Email addresses** are stored trimmed and in lower case (user-service Flyway V3), and every lookup ignores case. Flyway V4 adds a unique index on `lower(email)`, so two registrations at the same moment can't create two accounts (the second gets 409). If that migration fails on a database, it already holds such a pair: merge or rename one, then start again.
- **Sessions:**
  - Access tokens last 15 minutes (`jwt.expiration`). Login, registration and Google sign-in also return a refresh token (`jwt.refresh-expiration-days`, 30 days); only its SHA-256 is stored, in `refresh_tokens`.
  - `POST /api/auth/refresh` exchanges it for a new access token and a new refresh token, and the old one stops working. Using an already-used refresh token ends every session of that user, because it means the token was copied.
  - `POST /api/auth/logout` ends the session. A new password and a Google takeover end all sessions. After a password change in the profile, app and web sign in again with the new password, so only the other devices are signed out.
  - **App:** the refresh token is kept in the Keychain/Keystore. On a 401 the app renews once and repeats the request, and parallel requests share one renewal. If renewal is refused the user is signed out; if the server is unreachable the user stays signed in. At start an expired token is renewed the same way.
  - **Web:** the refresh token is an HttpOnly cookie (`bcube_refresh`, `SameSite=Strict`, path `/api/auth`, `Secure` over HTTPS) that page scripts cannot read. The web asks for it with `X-Refresh-Token-Transport: cookie`; the backend then leaves it out of the body, also on the Google redirect. The same header is required to use the cookie, so a cross-site form cannot renew a session. localStorage only marks that a session exists (`auth_refresh` = `cookie`); a token stored there by an older version is sent once and moved into the cookie. An expired token is renewed before a request is sent, and a 401 renews once. A Web Lock makes several tabs renew one after another, since a reused refresh token would end every session.
  - **Content-Security-Policy** (frontend nginx, also in production): scripts only from our own origin and Stripe, no inline scripts; Mapbox and Stripe frames/connections allowed; no framing of the site (`frame-ancestors 'none'`). Checked in Chrome: map, Stripe Elements and cookie renewal work without violations. A new external script or API (e.g. analytics) has to be added there.
- **Credit notes (Gutschriften):**
  - Every refund of an invoiced payment gets a credit note numbered `GS-{year}-{id}` (payment-service Flyway V3, `payment_refunds`). It refers to the invoice number and shows the refunded amount with net and VAT as negative values.
  - `PaymentResponse.creditNotes` lists them, and the PDF is at `GET /api/payments/{id}/credit-notes/{creditNoteId}`. App and web offer "Gutschrift € …" next to the invoice.
  - A payment refunded before its invoice was issued (a late payment) needs no credit note.
- **Invoices don't change:** when an invoice number is assigned, the buyer's name and email are saved on the payment (payment-service Flyway V4, read via user-service's internal endpoint). Invoices and credit notes always use that copy, so a later name or email change doesn't alter them, and they can still be produced after the account was deleted (invoices are kept for 7 years). Invoices issued before this get the copy on their first download.
- **CI:** `tests.yml` runs all backend tests (incl. Testcontainers) and the web tests on pull requests, and before every image build: `images.yml` only pushes images when they pass.
- **Deactivated cube:** its existing bookings stay valid on purpose. Deactivating only stops new bookings; deleting the cube cancels and refunds.

### Before launch

- Set `NUKI_MOCK_ENABLED: "false"` in `infra/k8s/overlays/prod/config.yaml` (the base config has `true`). Until then no code reaches a lock, but customers see one.
- Check that the production database has no two emails differing only in case (otherwise user-service's Flyway V4 stops the start).
- After installing Traefik: check that bookings log real visitor IPs (PROXY protocol).
- Restore a backup once into a test cluster (CloudNativePG recovery), so the procedure is known before it is needed.
- Switch Stripe to live keys (secret, webhook secret, and the `STRIPE_PUBLISHABLE_KEY` repository variable).
- Any new external script or API for the web must be added to the Content-Security-Policy in `bcube-web/nginx.conf`.

### Still open

- Privacy text: mention that report photos are stored to handle the report. Consider deleting the photos of resolved incidents after e.g. 90 days with a scheduled job.
- Server push (FCM/APNs) for admins on new incidents, once the Apple account exists.
- A checklist at check-out ("Licht aus", "Fenster zu") would be another rules field if wanted.
