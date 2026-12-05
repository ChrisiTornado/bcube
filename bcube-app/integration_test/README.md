# On-device tests

`auth_flow_test.dart` runs the real app on a simulator, emulator or phone against a running dev
stack, without mocks: real HTTP, Keychain/Keystore, navigation and page transitions. It covers
register → relaunch (session restored from secure storage) → logout → wrong password → login →
relaunch while signed out → password reset step 1.

```bash
docker compose up -d                       # repo root: full stack on localhost:4200
cd bcube-app
fvm flutter devices                        # pick a device id
fvm flutter test integration_test -d <device-id> --dart-define-from-file=env/dev.json
```

Each run registers a fresh `native-<timestamp>@bcube.test` account in the dev database.

- Use a simulator or emulator: the dev defaults are `localhost:4200` (iOS) and `10.0.2.2:4200`
  (Android emulator). A real phone needs a server override to the laptop's LAN address.
- Without mail credentials (`SPRING_MAIL_*` in `bcube-services/user-service/.env`) the backend answers
  the reset request with 500; the test accepts that and only checks that the app shows the error.
  The code and new-password steps are covered by `test/features/auth/auth_screens_test.dart`.
- Google sign-in is not covered here: it goes through Google's real login page.

Writing these tests: type with the `type` helper (it focuses the field first; on a device the
keyboard connection attaches asynchronously) and wait with `waitFor` instead of `pumpAndSettle`
(real network calls).
