# Erstes Deployment auf Hetzner – Schritt für Schritt

Diese Anleitung bringt bcube zum ersten Mal auf **https://bcube.at**. Arbeite sie von oben nach
unten ab und hake jeden Schritt ab. Am Ende jedes Schritts steht eine **Prüfung**: Mach erst
weiter, wenn sie klappt.

Für die Testumgebung **test.bcube.at** (eigener Server, keine Backups)
gibt es eine eigene, kürzere Anleitung: [`deployment-test.md`](deployment-test.md).

Hintergrund und Begriffe (Kubernetes, Traefik, Sealed Secrets, …) erklärt
[`infra/README.md`](../infra/README.md). Dort stehen auch die Befehle für den Alltag nach dem
ersten Deployment (neue Version, Rollback, Logs).

**Zeitbedarf:** 2–3 Stunden beim ersten Mal, davon viel Warten (DNS, Images bauen).
**Kosten:** ein Server (z. B. `cpx32`, 4 vCPU, 8 GB) und Object Storage für
Backups. Die aktuellen Preise siehst du in der Hetzner Console beim Anlegen.

---

## Überblick

| # | Schritt | Wo |
|---|---|---|
| 0 | Werkzeuge installieren | Mac |
| 1 | Server und Firewall | Hetzner Console |
| 2 | Server-IP und E-Mail eintragen | Repo |
| 3 | Server einrichten (ein Skript) | Mac → Server |
| 4 | DNS auf den Server zeigen lassen | Domain-Anbieter |
| 5 | Bucket für Backups | Hetzner Console |
| 6 | Images bauen lassen | GitHub |
| 7 | Secrets anlegen und verschlüsseln | Mac |
| 8 | Google, Apple, Stripe, E-Mail, Rechnungsdaten einrichten | Google / Apple / Stripe / Gmail |
| 9 | Deployen | Mac |
| 10 | Rauchtest | Browser + App |
| 11 | Live schalten | Stripe, Nuki |
| 12 | App Store und Google Play | App Store Connect / Play Console |
| 13 | Nachher: Backups, Updates, Notfall | – |

---

## 0. Werkzeuge installieren

```bash
brew install kubectl helm kubeseal k9s
ssh-keygen -t ed25519          # nur wenn ~/.ssh/id_ed25519 noch nicht existiert
```

- [ ] **Prüfung:** `kubectl version --client`, `helm version`, `kubeseal --version` geben je eine
  Version aus.

## 1. Server und Firewall

Du brauchst einen Hetzner-Server mit SSH-Zugang. Auf den Ports 80/443 darf nichts laufen (ein
altes nginx oder Docker-Compose vorher stoppen). Es gibt **keinen Load Balancer**: Alle Anfragen
gehen direkt an den Server, dort verteilt sie der Load Balancer von k3s.

In der Hetzner Console eine Firewall an den Server hängen (Cloud: **Firewalls**, dedizierter
Server: **Robot → Firewall**):

| Port | Quelle |
|---|---|
| 22 (SSH) | nur deine IP (`curl -4 ifconfig.me`) |
| 6443 (Kubernetes-API, für kubectl) | nur deine IP |
| 80, 443 | alle |

- [ ] **Prüfung:** `ssh root@<IP>` klappt, von einer fremden IP aus ist Port 6443 nicht erreichbar.

> Wechselt deine IP (anderes WLAN, neuer Router), trag die neue in der Firewall ein.

## 2. Server und E-Mail eintragen

```bash
cp infra/k8s/secrets.env.example infra/k8s/overlays/prod/secrets.env   # falls noch nicht vorhanden
```

Trag `SERVER_IP` (öffentliche IPv4 des Servers), `SSH_USER` (z. B. `deploy`, leer = `root`) und `LETSENCRYPT_EMAIL` (Let's Encrypt warnt dort vor
Ablauf von Zertifikaten) ein. Der Rest kann bis Schritt 7 warten. Die Datei ist git-ignoriert.

- [ ] **Prüfung:** `git status` zeigt `secrets.env` **nicht** an.

## 3. Server einrichten

```bash
./infra/k8s/cluster/setup-server.sh
export KUBECONFIG=$PWD/infra/k8s/cluster/kubeconfig
```

Das Skript installiert per SSH k3s (falls noch nicht vorhanden), speichert die `kubeconfig` und
installiert Traefik, cert-manager, CloudNativePG und Sealed Secrets. Belegt schon etwas die Ports
80/443 oder läuft k3s mit eigenem Traefik, bricht es ab, ohne etwas zu ändern.

- [ ] **Prüfung:** `kubectl get nodes` zeigt `Ready`.
- [ ] **Prüfung:** `kubectl -n traefik get svc traefik` zeigt unter `EXTERNAL-IP` die Server-IP.

> `kubeconfig` ist ein Admin-Schlüssel für den ganzen Cluster. Die Datei ist git-ignoriert.
> Leg eine Kopie in deinen Passwortmanager.

## 4. DNS

Beim Anbieter, bei dem `bcube.at` registriert ist:

| Typ | Name | Wert |
|---|---|---|
| A | `@` (also `bcube.at`) | Server-IP |
| A | `www` | Server-IP |

MX-Einträge nicht anfassen, sonst geht E-Mail auf der Domain kaputt. Läuft unter bcube.at noch
eine andere Website, ist sie ab jetzt nicht mehr erreichbar.

- [ ] **Prüfung:** `dig +short bcube.at` und `dig +short www.bcube.at` geben die Server-IP aus.
  Das kann bis zu ein paar Stunden dauern; Schritte 5–8 gehen parallel.

## 5. Bucket für Backups

1. Hetzner Console → **Object Storage → Bucket erstellen**: Name `bcube-backups`, Standort
   **Falkenstein (fsn1)**, Sichtbarkeit **privat**.
   Ist der Name vergeben, nimm einen anderen und trag ihn in
   `infra/k8s/overlays/prod/backup.yaml` ein.
2. **Zugangsdaten erstellen** (S3-Credentials). Access Key und Secret Key kommen in Schritt 7 in
   die Secrets. Der Secret Key wird nur einmal angezeigt.

- [ ] **Prüfung:** Der Bucket steht in der Liste, die Zugangsdaten liegen im Passwortmanager.

## 6. Images bauen lassen (GitHub Actions)

1. GitHub-Repo → **Settings → Secrets and variables → Actions → Variables**:
   - `MAPBOX_TOKEN`: der öffentliche Mapbox-Token (`pk.ey…`)
   - `STRIPE_PUBLISHABLE_KEY`: für den ersten Durchlauf **`pk_test_…`** (siehe Schritt 11)
2. **Actions → Images → Run workflow** (oder einfach auf `main` pushen). Der Lauf baut 6 Images
   und taggt sie mit `sha-xxxxxxx`. Den Tag findest du im Log des Laufs.
3. Damit der Cluster die privaten Images laden darf: GitHub → Profil → **Settings → Developer
   settings → Personal access tokens (classic) → Generate new token**, nur Scope
   **`read:packages`**, Ablaufdatum z. B. 1 Jahr. Den Token brauchst du in Schritt 7.

- [ ] **Prüfung:** Der Lauf ist grün; unter **Packages** im Repo stehen 6 Images mit dem Tag.

## 7. Secrets anlegen und verschlüsseln

```bash
# die Datei aus Schritt 2: infra/k8s/overlays/prod/secrets.env
```

Füll jede Zeile aus. Über jeder Zeile steht, wie du den Wert erzeugst. Wichtig:

- **Neue Werte für Produktion.** Nimm nichts aus deinen lokalen `.env`-Dateien (neuer JWT-Key,
  neuer Internal Key, neue DB-Passwörter, neuer AES-Key).
- `JWT_KEY_ID`: z. B. `bcube-2026-12`.
- `ACCESS_AES_KEY`: **nie wieder ändern**, sobald es Zutrittscodes gibt.
- `ADMIN_BOOTSTRAP_EMAIL` / `ADMIN_BOOTSTRAP_PASSWORD`: legt beim Start den ersten Admin an.
  Nimm ein starkes Passwort und ändere es nach dem ersten Login.
- `SPRING_MAIL_USERNAME` / `SPRING_MAIL_PASSWORD`: siehe Schritt 8d.
- `STRIPE_SECRET_KEY`: für den ersten Durchlauf `sk_test_…`.
- `STRIPE_WEBHOOK_SECRET`: kommt aus Schritt 8c. Du kannst es zuerst leer lassen und nachtragen.
- `GHCR_USERNAME` / `GHCR_TOKEN`: dein GitHub-Benutzername und der Token aus Schritt 6.3.

Dann verschlüsseln:

```bash
./infra/k8s/make-secrets.sh --seal infra/k8s/overlays/prod/secrets.env \
  > infra/k8s/overlays/prod/sealed-secrets.yaml
```

`sealed-secrets.yaml` ist verschlüsselt und darf ins Repo. Die Klartext-Datei `secrets.env`
gehört in den Passwortmanager: Sie ist die einzige lesbare Kopie.

- [ ] **Prüfung:** `git status` zeigt `sealed-secrets.yaml`, aber **nicht** `secrets.env`.
- [ ] **Prüfung:** `grep -c "=$" infra/k8s/overlays/prod/secrets.env` zählt nur Zeilen, die
  absichtlich leer sind (z. B. `INCIDENT_NOTIFY_EMAILS`).

## 8. Google, Apple, Stripe, E-Mail, Rechnungsdaten

### 8a. Google-Login

Google Cloud Console → **APIs & Services → Credentials** → OAuth-Client → **Authorized redirect
URIs** → `https://bcube.at/login/oauth2/code/google` hinzufügen. Steht der OAuth-Consent-Screen
noch auf „Testing“, können sich nur eingetragene Testnutzer anmelden: vor dem Livegang auf
„In production“ stellen. Dafür verlangt Google auf dem Consent-Screen den App-Namen, ein Logo, die
Support-Adresse und die Links zu Datenschutz und AGB (`https://bcube.at/legal`).

Für die **Android-App** braucht es zusätzlich einen OAuth-Client vom Typ *Android* mit Paketname
`at.bcube.app` und dem **SHA-1 des App-Signaturschlüssels**. Den zeigt die Play Console unter
*Einrichten → App-Integrität*, sobald die App einmal hochgeladen ist (Schritt 12). Fehlt er, scheitert
der Google-Login nur in der Play-Version, im Debug-Build geht er.

### 8b. Apple-Login

Braucht den Apple Developer Account (99 €/Jahr). Den brauchst du ohnehin für App Store und
TestFlight; Sign in with Apple kostet nichts extra. Für die iOS-App ist es praktisch Pflicht:
Wer Google-Login anbietet, muss laut App-Store-Richtlinie 4.8 auch eine datensparsame
Alternative anbieten, sonst droht die Ablehnung im Review.

Ohne diesen Schritt fehlt der Apple-Knopf im Web, und in der App antwortet der Server „nicht
eingerichtet“. Alles andere läuft.

1. [developer.apple.com](https://developer.apple.com/account) → **Certificates, Identifiers &
   Profiles → Identifiers**:
   - App-ID `at.bcube.app` öffnen → Capability **Sign in with Apple** anhaken → speichern.
     (Das Entitlement liegt schon in `bcube-app/ios/Runner/Runner.entitlements`.)
   - **+** → **Services IDs** → Identifier `at.bcube.web`, Beschreibung „bcube Web“ → anlegen.
     Dann öffnen → **Sign in with Apple** → **Configure**: Primary App ID `at.bcube.app`,
     Domain `bcube.at`, Return URL `https://bcube.at/auth/apple` → speichern.
2. GitHub → Repository → **Settings → Secrets and variables → Actions → Variables**:
   `APPLE_SERVICES_ID` = `at.bcube.web`. Erst danach (Schritt 6) zeigt das Web den Knopf.
3. Der Server kennt beide IDs schon: `APPLE_CLIENT_IDS` in `infra/k8s/overlays/prod/config.yaml`.
4. **Private Relay:** Wer bei Apple „E-Mail verbergen“ wählt, hat eine Adresse
   `…@privaterelay.appleid.com`. Apple stellt Mails dorthin nur zu, wenn der Absender registriert
   ist: **Services → Sign in with Apple for Email Communication → Configure** → die Absenderadresse
   aus 8d (`SPRING_MAIL_USERNAME`) eintragen. Ohne das kommen Buchungsmails bei diesen Nutzern
   nicht an.

5. **Token-Widerruf beim Löschen eines Kontos** (App-Store-Pflicht 5.1.1(v)): **Keys → +** →
   Name „bcube Sign in with Apple“, **Sign in with Apple** anhaken → Configure → Primary App ID
   `at.bcube.app` → Register → die `.p8`-Datei **einmalig** herunterladen.
   - `APPLE_TEAM_ID` (oben rechts im Developer-Portal) und `APPLE_KEY_ID` (Key-ID des neuen Keys) in
     `infra/k8s/overlays/prod/config.yaml` eintragen.
   - Den Inhalt der `.p8` als `APPLE_PRIVATE_KEY` in `secrets.env` (Zeilenumbrüche als `\n`), dann
     versiegeln (Schritt 7).
   - Ohne den Key klappt der Login trotzdem, aber Apple-Konten werden beim Löschen nicht bei Apple
     abgemeldet und der user-service warnt im Log. Die `.p8` nicht verlieren und nicht wechseln: Mit
     ihr sind die gespeicherten Tokens verschlüsselt.

Lokal testen: Apple erlaubt kein `localhost`. Im Web geht es also erst auf `bcube.at`. Die App
(Debug-Build `at.bcube.app.dev`) funktioniert gegen den lokalen Docker-Stack, wenn die App-ID
`at.bcube.app.dev` ebenfalls „Sign in with Apple“ hat; `docker-compose.yml` setzt sie als
Standard für `APPLE_CLIENT_IDS`.

### 8c. Stripe-Webhook

Stripe Dashboard (zuerst im **Testmodus**) → **Developers → Webhooks → Add endpoint**:
- URL: `https://bcube.at/api/payments/webhook`
- Events: `payment_intent.succeeded` und `payment_intent.payment_failed` (mehr verarbeitet der
  payment-service nicht)

Das Signing Secret (`whsec_…`) kommt als `STRIPE_WEBHOOK_SECRET` in `secrets.env`, dann Schritt 7
(versiegeln) wiederholen.

Fällt der Webhook aus, bleibt keine Buchung hängen: Nach der Kartenzahlung fragt der payment-service
selbst bei Stripe nach, und ein Hintergrundjob prüft jede Minute die offenen Zahlungen der letzten
zwei Stunden. Der Webhook bleibt trotzdem nötig, er ist der schnellste Weg.

Das Formular bietet nur Karte an, dazu Apple Pay und Google Pay, wenn das Gerät sie hat. Link,
Klarna und andere Dienste tauchen nicht auf (`payment_method_types=card`). In den Stripe-Einstellungen
unter **Payment methods** muss dafür nichts umgestellt werden.

### 8d. E-Mail (Gmail)

1. Ein eigenes Google-Konto für bcube (z. B. `noreply@…` oder ein Gmail-Konto), mit
   **2-Faktor-Anmeldung**.
2. Google-Konto → **Sicherheit → App-Passwörter** → neues App-Passwort „bcube“.
3. `SPRING_MAIL_USERNAME` = die Adresse, `SPRING_MAIL_PASSWORD` = das App-Passwort (16 Zeichen,
   ohne Leerzeichen). Nicht das normale Passwort: das lehnt Gmail mit „Authentication failed“ ab.
4. Lokal (Docker) gehören dieselben zwei Werte in die `.env` im Hauptordner. Fehlen sie, gehen
   keine Mails hinaus; der user-service loggt dann „Authentication failed“.

Gmail erlaubt etwa 500 Mails pro Tag. Das reicht für ~100 Nutzer. Später kann ein Anbieter wie
Brevo oder Postmark mit eigener Domain dazukommen; dafür ändern sich nur Host, Port und Login.

### 8e. Rechnungsdaten und Alarm-Empfänger

- `infra/k8s/overlays/prod/config.yaml`: `INVOICE_STREET`, `INVOICE_ZIP_CITY`, `INVOICE_UID`,
  `INVOICE_COMPANY_REGISTER` (z. B. `FN 123456a, Handelsgericht Wien`), `INVOICE_PHONE`.
  `INVOICE_VAT_PERCENT` bleibt `"20"` (GmbH). Gleiche Angaben wie im Impressum.
- `secrets.env`: `ALERT_NOTIFY_EMAILS` = wer Alarm-Mails bekommt (Türcode fehlt, Erstattung
  gescheitert, Schloss-Batterie), mehrere mit Komma. Leer = alle Admins.
- Jede Rechnung speichert die Firmendaten ihres Ausstellungstags. Was vor dem Eintragen ausgestellt
  wurde, bleibt so, also **vor der ersten echten Zahlung** eintragen.

- [ ] **Prüfung:** Log des payment-service zeigt beim Start keine Warnung „Rechnungsangaben
  unvollständig“.

- [ ] **Prüfung:** Google, Stripe und E-Mail erledigt (Apple spätestens vor dem App-Store-Upload); nach einer Änderung an `secrets.env` neu
  versiegelt.

### 8f. Logo und andere Assets

Das Logo liegt an vier Stellen, jeweils im Repo und in das Image eingebaut. Es braucht also keinen
eigenen Speicher und keinen CDN:

| Wo | Datei | Wofür |
|----|-------|-------|
| Web | `bcube-web/src/assets/images/bcube-logo-white.png` | Kopfzeile der Seite (dunkler Hintergrund) |
| Mails | `bcube-services/user-service/src/main/resources/mail/bcube-logo-white.png` | hängt in jeder Mail als eingebettetes Bild (`cid:bcube-logo`), lädt also nichts aus dem Netz |
| Rechnung, Gutschrift | `bcube-services/payment-service/src/main/resources/invoice/bcube-logo-dark.png` | rechts oben auf dem PDF (dunkle Variante für weißes Papier) |
| App | `bcube-app/assets/images/`, `bcube-app/assets/icon/` | Splash, Icon, Kopfzeile |

Neues Logo: alle Dateien ersetzen (gleicher Name, PNG mit transparentem Hintergrund), dann die Images
neu bauen lassen (Schritt 6). Die dunkle Variante für die Rechnung ist die weiße, eingefärbt auf
`#111111`.

Bilder der Cubes lädt der Admin im Web hoch; sie liegen in der Datenbank des studio-service und
kommen mit deren Backup (Schritt 5) mit.

## 9. Deployen 🚀

```bash
./infra/k8s/deploy.sh sha-xxxxxxx       # der Tag aus Schritt 6
```

Das Skript wartet, bis alle 6 Deployments laufen. Beim allerersten Mal sind ein paar Neustarts
normal: Die Services warten auf die Datenbank.

- [ ] **Prüfung:** `kubectl -n bcube get pods`: alles `Running`, `READY 1/1`.
- [ ] **Prüfung:** `kubectl -n bcube get certificate`: `READY True` (kann nach dem ersten Deploy
  1–2 Minuten dauern; DNS aus Schritt 4 muss schon stimmen).
- [ ] **Prüfung:** https://bcube.at lädt mit Schloss-Symbol, https://www.bcube.at leitet weiter.

Klappt etwas nicht: Tabelle „When something goes wrong“ in `infra/README.md`, Abschnitt 7.

## 10. Rauchtest

Mit Stripe noch im **Testmodus** einmal alles durchklicken:

- [ ] Als Admin (Bootstrap-Konto) anmelden, **Passwort ändern**.
- [ ] Admin: einen Cube anlegen (Bilder, Preis, Adresse, Smartlock-ID, *Zugang*). Er erscheint
  auf der Karte.
- [ ] Mit einem zweiten Konto registrieren: Die Mail mit dem **Bestätigungscode** kommt an.
  Vor dem Bestätigen ist Buchen gesperrt; nach dem Code kommt die Willkommensmail.
- [ ] Mit **Google** anmelden (und mit **Apple**, falls 8b eingerichtet ist).
- [ ] **Mein Cube**: Lichtprofil speichern, in der App öffnen: gleiche Werte.
- [ ] Einen Slot buchen und mit der Stripe-Testkarte `4242 4242 4242 4242` bezahlen: Buchung
  erscheint, Bestätigungsmail und Zahlungsbeleg kommen an, die Rechnung kommt noch nicht.
- [ ] Nach dem Check-out: Mail mit der Rechnung als PDF (mit euren Firmendaten aus 8e), auch bei der
  Buchung herunterladbar.
- [ ] Buchung stornieren: Stornomail und Erstattung kommen an.
- [ ] Sprache auf **English** stellen (Profil → Sprache): Seite, Fehlermeldungen und die nächste
  Mail sind Englisch.
- [ ] **App:** `bcube-app/env/prod.json` aus `prod.example.json` anlegen (zuerst mit `pk_test_…`),
  App bauen, anmelden, buchen, einchecken.
- [ ] Backups: `kubectl -n bcube get backups` zeigt am nächsten Morgen ein `completed`.

## 11. Live schalten

Erst wenn der Rauchtest durch ist:

1. **Stripe live:** Konto im Stripe Dashboard vollständig verifizieren (Firma, Bankkonto).
   Dann im **Live-Modus**:
   - Webhook wie in 8c noch einmal anlegen (Live hat eigene Webhooks und ein eigenes `whsec_…`).
   - `STRIPE_SECRET_KEY=sk_live_…`, `STRIPE_WEBHOOK_SECRET=whsec_…` (live) in `secrets.env`,
     neu versiegeln, `kubectl apply -f infra/k8s/overlays/prod/sealed-secrets.yaml`,
     `kubectl -n bcube rollout restart deploy/payment-service`.
   - GitHub-Variable `STRIPE_PUBLISHABLE_KEY=pk_live_…`, Images neu bauen, mit dem neuen Tag
     deployen.
   - **Apple Pay (Web):** Settings → Payment methods → Apple Pay → Domain `bcube.at` hinzufügen.
   - In der App `prod.json` auf `pk_live_…` umstellen, neu bauen.
2. **Nuki:** In `infra/k8s/overlays/prod/config.yaml` unter `data:` die Zeile
   `NUKI_MOCK_ENABLED: "false"` ergänzen (die Basis steht auf `"true"`), den echten
   `NUKI_API_TOKEN` in `secrets.env` eintragen und versiegeln, dann mit dem aktuellen Tag
   `./infra/k8s/deploy.sh sha-…` ausführen. Admin → **Schlösser** zeigt danach keine
   Testmodus-Warnung mehr und listet jedes Schloss mit Status und Batterie.

   **Nuki vor Ort durchtesten** (mit einem Testkonto und einer kurzen Buchung):
   - [ ] Jeder Cube hat die richtige **Smartlock-ID** (Schlösser-Seite: kein „Nuki kennt dieses
     Schloss nicht“, kein „Keinem Cube zugeordnet“).
   - [ ] Der API-Token darf Codes anlegen und löschen und das Schloss öffnen (Nuki Web →
     API → Token mit allen Smartlock-Rechten).
   - [ ] Bezahlen → der Code taucht in der Nuki-App beim Keypad auf und öffnet die Tür **ab
     Beginn**, vorher nicht.
   - [ ] Code am Keypad eingeben → innerhalb einer Minute erscheint in Web/App der Check-in (nicht
     schließbar). Kommt er nicht: Schloss ohne WLAN/Bridge, oder der Name im Nuki-Protokoll weicht ab.
   - [ ] Stornieren → der Code verschwindet aus der Nuki-App (spätestens nach 5 min).
   - [ ] Nach dem Ende ist der Code weg.
   - [ ] **Fernöffnung:** Schlösser → „Tür aus der Ferne öffnen“ öffnet wirklich. Das braucht eine
     **Nuki Bridge oder ein Schloss mit WLAN**. Ohne Verbindung gehen Codes, die Fernöffnung aber nicht.
   - [ ] Batterie auf der Schlösser-Seite sichtbar. Bei „kritisch“ kommt eine Alarm-Mail.
   - [ ] Kurz WLAN/Bridge trennen und buchen: Die Buchung bleibt bestätigt, die App zeigt „Dein
     Türcode wird gerade erstellt“. Nach dem Wiederverbinden kommt der Code innerhalb von 2 min.
   - [ ] **Notfallnummer** aufs Schild an der Tür (für den Fall, dass Handy und Code versagen).
3. **Rechtliches:** Impressum, Datenschutz und AGB mit den echten Firmendaten füllen (die Seite
   enthält noch Platzhalter wie `FN 123456a`).
4. Eine echte Buchung mit einer echten Karte machen und sie danach als Admin erstatten.

- [ ] **Prüfung:** Echte Zahlung kommt im Stripe-Live-Dashboard an, die Erstattung auch;
  der Zutrittscode öffnet das echte Schloss.

## 12. App Store und Google Play

Was die Stores verlangen und wie weit wir sind: [App Store & Google Play](concepts/app-stores.md).
Vor dem ersten Einreichen:

**Apple (App Store Connect)**
- [ ] Sign in with Apple inklusive Key für den Token-Widerruf (Schritt 8b, Punkt 5).
- [ ] **App-Datenschutz** ausfüllen: E-Mail, Name, Telefon, Adresse, Fotos (freiwillig), Nutzer-ID,
  Zahlungsinfo (über Stripe). Alles „zur App-Funktion“, kein Tracking. Muss zu
  `ios/Runner/PrivacyInfo.xcprivacy` passen.
- [ ] Englische Texte für Kamera und Fotos (`InfoPlist.strings`, en). Heute gibt es sie nur auf Deutsch.
- [ ] Datenschutz-URL und Support-Adresse im Store-Eintrag.
- [ ] **Review-Zugang** in den Notizen: ein Testkonto (`…@example.com`) mit einer Buchung. Dazu der
  Hinweis, dass die Tür ein physisches Nuki-Schloss ist und der Code nur vor Ort wirkt.
- [ ] Screenshots Deutsch und Englisch; TestFlight-Durchlauf vor dem Einreichen.

**Google (Play Console)**
- [ ] **Upload-Key** erzeugen und sicher ablegen (nicht im Repo). Play App Signing aktivieren.
- [ ] SHA-1 des App-Signaturschlüssels beim Google-Login eintragen (Schritt 8a).
- [ ] **Data-Safety-Formular**: dieselben Daten wie bei Apple; verschlüsselt übertragen; löschbar.
- [ ] **Konto löschen**: Web-Adresse angeben (Login auf `https://bcube.at` → Profil → Konto löschen).
- [ ] Inhaltseinstufung, Zielgruppe (keine Kinder), Datenschutz-URL.
- [ ] Interner Test → geschlossener Test. Neue Entwicklerkonten brauchen vor „Produktion“ einen
  geschlossenen Test mit Testerinnen und Testern über mehrere Tage; die genauen Vorgaben zeigt die
  Play Console.

- [ ] **Prüfung:** Beide Apps im Store-Testkanal installiert. Google- und Apple-Login, Buchen und
  Konto löschen funktionieren dort.

## 13. Nach dem Livegang

| Was | Wann | Wie |
|---|---|---|
| Backups prüfen | wöchentlich | `kubectl -n bcube get backups` |
| Neue Version | bei Bedarf | Merge auf `main` → Tag aus Actions → `./infra/k8s/deploy.sh sha-…` |
| Uptime-Monitor | einmalig | z. B. UptimeRobot: `https://bcube.at` und die Health-Endpunkte jede Minute, Mail/SMS ans Team ([Betrieb & Alarme](concepts/betrieb-und-alarme.md)) |
| Nuki-Batterien | bei Alarm-Mail | Batterie tauschen, bevor Codes nicht mehr gehen |
| Rollback | im Fehlerfall | `./infra/k8s/deploy.sh <vorheriger Tag>` |
| GHCR-Token erneuern | vor Ablauf (Schritt 6.3) | neuer Token → `secrets.env` → versiegeln → apply |
| Server-Updates | alle paar Monate | k3s-Installer auf dem Server mit neuerer `INSTALL_K3S_VERSION` und `--disable traefik`; Add-ons in `install-addons.sh` |
| Restore üben | einmal vor dem Livegang, dann jährlich | CloudNativePG „Recovery“ in einen Test-Cluster |

Liste der Geheimnisse, die du sicher aufbewahren musst: `kubeconfig`,
`overlays/prod/secrets.env`, die Object-Storage-Zugangsdaten, das Gmail-App-Passwort und der
GHCR-Token. Ohne `secrets.env` und `kubeconfig` lässt sich der Cluster nicht mehr verwalten.
