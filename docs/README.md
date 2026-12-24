# bcube – das Konzept auf einen Blick

bcube vermietet **Proberäume („Cubes“) in Wien stundenweise**. Musiker:innen buchen und bezahlen
online, kommen mit einem **Türcode** ohne Schlüsselübergabe hinein und finden ihr Licht so vor, wie
sie es mögen. Web und App können dasselbe, die Regeln kommen immer vom Server.

```mermaid
flowchart LR
    U([🎸 Musiker:in]) -->|bucht| W[Web / App]
    W -->|bezahlt| S[(Stripe)]
    W -->|Buchung bestätigt| M[✉️ Mail + 🔔 Erinnerung]
    M --> C[Check-in in der App]
    C -->|Türcode| D[🚪 Nuki-Schloss am Cube]
    D --> R[🎶 Session im Cube]
    R --> O[Check-out]
```

## Die Konzepte in Kürze

| Thema | Kurz erklärt | Details |
|---|---|---|
| 🏗️ **Aufbau** | Fünf kleine Spring-Boot-Dienste mit je eigener Datenbank, davor Web (Angular) und App (Flutter). Ein Proxy leitet `/api/...` an den richtigen Dienst. | [Architektur](concepts/architektur.md) |
| 👤 **Konto & Anmeldung** | Anmelden mit E-Mail, Google oder Apple. Neue E-Mail-Konten kommen erst mit dem 6-stelligen Code aus der Mail hinein (15 min gültig). | [Konto & Anmeldung](concepts/konto-und-anmeldung.md) |
| 📅 **Buchen & Bezahlen** | Freie Zeit im 15-Minuten-Raster wählen, mit Karte, Apple Pay oder Google Pay zahlen (Stripe). Storno bis 48 h vorher kostenlos, bis 24 h vorher 50 % zurück, danach nichts. | [Buchung & Bezahlung](concepts/buchung-und-bezahlung.md) |
| 🚪 **Zutritt (Nuki)** | Jede Buchung bekommt einen eigenen Code am Türschloss, gültig nur in ihrem Zeitfenster. Die App speichert ihn vorab, darum klappt der Zutritt auch **ohne Netz** vor der Tür. | [Zutritt & Offline](concepts/zutritt-offline.md) |
| ✉️ **Mails & Benachrichtigungen** | Zwölf Mails im bcube-Design, in der Sprache des Kontos. Die App erinnert lokal vor Beginn und Ende, ganz ohne Push-Server. | [Mails & Benachrichtigungen](concepts/mails-und-benachrichtigungen.md) |
| 📱 **Web am Handy** | Jede Seite hat eine Desktop- und eine eigene Handy-Ansicht (bis 800 px Breite). Die Logik liegt einmal, nur Aufbau und Styles unterscheiden sich. | [Web: Desktop- und Handy-Ansicht](concepts/web-handy-ansicht.md) |
| 🌍 **Sprache** | Deutsch und Englisch. Die Sprache hängt am Konto: einmal gewählt, gilt sie in Web, App und Mails. | [Sprache](concepts/sprache.md) |
| 💡 **Mein Cube (Licht)** | Jede:r stellt Helligkeit, Farbe oder Szene für den LED-Streifen ein. Der Server speichert das Profil und den Verlauf, später für Empfehlungen. | [Mein Cube](concepts/mein-cube-licht.md) |
| 🛠️ **Admin** | Admins verwalten Cubes, Nutzer:innen, Gutscheine, Meldungen und Schlösser und sehen ein Protokoll aller Änderungen. | [Admin-Bereich](concepts/admin.md) |
| 🚨 **Betrieb & Alarme** | Was schiefgehen kann und wer davon erfährt: Alarm-Mails ans Team (Türcode fehlt, Erstattung gescheitert, Batterie), Fernöffnung, Uptime-Monitor. | [Betrieb & Alarme](concepts/betrieb-und-alarme.md) |
| 📱 **App Store & Google Play** | Was die Stores verlangen (Konto löschen, Apple-Token widerrufen, Datenschutz-Angaben, keine Exact Alarms) und was davon noch offen ist. | [App Stores](concepts/app-stores.md) |
| 🔐 **Sicherheit** | Kurzlebige signierte Tokens, Rollen, interne Schlüssel zwischen den Diensten, Codes verschlüsselt gespeichert. | [Sicherheit](concepts/sicherheit.md) |

## Betrieb

- [Erstes Deployment auf Hetzner](deployment-hetzner.md): Schritt für Schritt bis live.
- [Raspberry Pi 5 im Cube](raspberry-pi-setup.md): Einrichtung für das Studiolicht.
- [Flutter-Umstieg](flutter-migration-strategy.md): warum und wie die App neu gebaut wurde.
- [Infrastruktur](../infra/README.md): Kubernetes, Backups, Fehlersuche.
