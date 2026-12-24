# Mails & Benachrichtigungen

[← Übersicht](../README.md)

**Kurz:** Alle Mails haben dasselbe bcube-Design: dunkler Kopf mit Logo, warmer Farbverlauf, ein
Emoji pro Mail und eine kleine Zeile „your time to create ♪“. Sie kommen in der Sprache des Kontos.
Die App erinnert mit **lokalen** Benachrichtigungen. Dafür braucht es keinen Push-Server.

## Das Design

```
┌──────────────────────────────────────────┐
│ ▣ bcube            deine Zeit, kreativ… ♪│  ← dunkler Kopf
├══════ orange → koralle → violett ════════┤
│  (🎸)                                    │  ← Emoji im farbigen Kreis
│  GEBUCHT                                 │  ← Badge (Farbe je Art)
│  Deine Session steht                     │
│  Hallo Anna, dein Cube ist reserviert…   │
│  ┌ Cube ……………………… Cube Neubau ┐          │
│  │ Datum ……………… 05. März 2027 │          │  ← Faktenbox
│  └ Uhrzeit ………… 18:00–21:00 ┘          │
│  [ Buchung ansehen ]                     │  ← oranger Knopf
│  ▌So kommst du rein: …                   │  ← Hinweis
├──────────────────────────────────────────┤
│ 🎶 Bühne frei für deine Ideen.           │
│ bcube · Wien · Fragen? Einfach antworten │
└──────────────────────────────────────────┘
```

- Absender **„bcube“**, dazu eine **Textversion** jeder Mail (besser gegen Spamfilter).
- Betreff mit Details, z. B. `🎸 Gebucht: Cube Neubau, 05. März 2027`. Sicherheitsmails ohne Emoji.
- Gemeinsames Layout in `user-service/src/main/resources/templates/email/layout.html`; jede Mail
  liefert nur ihren Inhalt.

## Alle Mails

| Mail | Wann | Emoji |
|---|---|---|
| Bestätigungscode | Registrierung, neue Adresse | ✉️ |
| Willkommen | nach der Bestätigung | 🎧 |
| Gebucht | Zahlung erfolgreich | 🎸 |
| Zahlungsbeleg | Zahlung erfolgreich | 🧾 |
| Rechnung (PDF) | nach dem Check-out bzw. nach dem Besuch | 🧾 |
| Zahlung fehlgeschlagen | Stripe lehnt ab | ⚠️ |
| Erinnerung | 24 h vor Beginn, nur wenn früher gebucht (abschaltbar) | ⏰ |
| Türcode | 1 h vor Beginn, bzw. sobald der Code existiert | 🔑 |
| Storniert | Storno durch Kund:in oder Admin | 🗓️ |
| Rückerstattung | Geld geht zurück | 💸 |
| Passwort-Code / geändert | Passwort vergessen | 🔐 / 🔒 |
| Konto gelöscht | Konto gelöscht | 👋 |
| Neue Meldung (Admins) | Problem beim Check-in/-out | 🛠️ |

## App-Benachrichtigungen

```mermaid
timeline
    title Rund um eine Session
    1 h vorher : 🎶 „Gleich geht's los“ (mit Check-in-Zeit)
    30 / 15 / 5 min vor Ende : ⏳ „Noch 15 Minuten“, Zeit für den letzten Take 🎤
```

- Lokal geplant, sobald die Buchungen geladen sind. Das klappt ohne Internet und ohne Push-Dienst.
- Zeiten kommen vom Server, in den Einstellungen abschaltbar.
- Tippen öffnet die Buchung.

### Braucht es echte Push-Nachrichten?

Für die Kund:innen: **noch nicht.** Alles Planbare (Erinnerungen) geht lokal, alles andere kommt per
Mail. Push lohnt sich später für Dinge, die *unerwartet* passieren: Storno durch einen Admin, eine
neue Meldung für Admins, ein freier Slot. Dafür braucht es Firebase Cloud Messaging und den Apple Push
Key (Developer Account). Plan und Alarm-Mails fürs Team: [Betrieb & Alarme](betrieb-und-alarme.md).
