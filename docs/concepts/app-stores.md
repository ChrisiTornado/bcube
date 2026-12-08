# App Store & Google Play

[← Übersicht](../README.md)

**Kurz:** Beide Stores haben Pflichten, die über „die App läuft“ hinausgehen: Konto löschen, Daten
offenlegen, keine unnötigen Berechtigungen. Diese Seite hält fest, was verlangt ist und wo wir stehen.
✅ erledigt · 🟡 vorbereitet, braucht noch etwas von euch · ⬜ offen.

```mermaid
flowchart LR
    B[Build mit dart-defines] --> T[TestFlight / interner Test]
    T --> R{Review}
    R -->|Formulare + Pflichten ok| L([Live])
    R -->|abgelehnt| F[Fix] --> B
```

## Apple (App Store)

| Pflicht | Stand | Wie bei uns |
|---|---|---|
| Sign in with Apple, wenn es Google-Login gibt (4.8) | ✅ | Apple-Login in App und Web. |
| Konto in der App löschen (5.1.1(v)) | ✅ | Einstellungen → Konto löschen. Geht nicht bei offenen Buchungen, die App erklärt warum. |
| Apple-Token beim Löschen widerrufen | 🟡 | Eingebaut: der Code aus dem Login wird gegen ein Token getauscht (verschlüsselt gespeichert) und beim Löschen bei Apple widerrufen. **Braucht** `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` (Key „Sign in with Apple“ im Developer-Portal). Ohne sie: Warnung im Log. |
| Privacy Manifest (`PrivacyInfo.xcprivacy`) | ✅ | E-Mail, Telefon, Nutzer-ID, Fotos; nur für die App-Funktion, kein Tracking. |
| App-Privacy-Angaben in App Store Connect | ⬜ | Dieselben Daten wie im Manifest eintragen, plus Zahlungsinfo (über Stripe). |
| Begründungstexte für Kamera und Fotos | ✅ | `Info.plist`, auf Deutsch (Englisch über `InfoPlist.strings` noch ⬜). |
| Zahlungen für reale Leistungen über Stripe statt In-App-Kauf (3.1.3(e)) | ✅ | Proberaum-Miete ist eine Leistung außerhalb der App, darf extern bezahlt werden. |
| Test-Zugang für das Review | ⬜ | Ein Testkonto (`@example.com`) mit Buchung und Nuki im Testmodus in den Review-Notizen. |
| Push (APNs) | ⬜ | Noch keine Push-Nachrichten (siehe [Betrieb & Alarme](betrieb-und-alarme.md)). Lokale Erinnerungen brauchen keinen APNs-Schlüssel. |

## Google (Play Store)

| Pflicht | Stand | Wie bei uns |
|---|---|---|
| Keine „Exact alarm“-Berechtigung ohne Wecker-/Kalender-Zweck | ✅ | `SCHEDULE_EXACT_ALARM` entfernt. Erinnerungen laufen „ungefähr pünktlich“ (Android darf wenige Minuten schieben). |
| Benachrichtigungen erst nach Nachfrage (Android 13+) | ✅ | Die App fragt beim ersten Einplanen. |
| Konto löschen in der App **und** über eine Web-Adresse | ✅ | In der App und im Web (Einstellungen). Im Play-Formular die Web-Adresse angeben. |
| Data-Safety-Formular | ⬜ | E-Mail, Name, Telefon, Adresse, Fotos (freiwillig), Zahlungen über Stripe; verschlüsselt übertragen; löschbar. |
| Google-Login: OAuth-Zustimmungsseite veröffentlicht | ⬜ | In der Google Cloud Console von „Testing“ auf „In production“ stellen, sonst nur Testnutzer:innen. |
| Target-SDK aktuell | ✅ | Folgt Flutter (`flutter.targetSdkVersion`). |
| App-Signatur / Upload-Key | ⬜ | Upload-Key erzeugen, sicher ablegen; SHA-1 für Google-Login hinterlegen. |

## Beide

- **Datenschutzerklärung** und **AGB** sind öffentlich erreichbar (Web, `/datenschutz`, `/agb`) und in
  der App verlinkt. Platzhalter (Adresse, UID, Firmenbuch) vor dem Einreichen füllen.
- **Support-Adresse** im Store-Eintrag: dieselbe wie im Impressum.
- **Screenshots** in Deutsch und Englisch, die App kann beides.
