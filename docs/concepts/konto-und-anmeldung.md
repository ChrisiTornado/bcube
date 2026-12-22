# Konto & Anmeldung

[← Übersicht](../README.md)

**Kurz:** Drei Wege hinein: E-Mail mit Passwort, Google oder Apple. Wer sich per E-Mail oder
neu mit Google registriert, gibt danach den 6-stelligen Code aus der Mail ein. Erst der Code meldet
an: ohne ihn kommt niemand ins Konto. Fehlen Name, Telefon, Adresse oder die AGB, fragt Web oder App danach.

```mermaid
flowchart TD
    A[Registrieren] --> B{Wie?}
    B -->|E-Mail / Google neu| C[Konto angelegt<br/>✉️ Code per Mail]
    B -->|Apple| D[Konto angelegt<br/>Adresse schon bestätigt]
    C --> E[Code eingeben]
    E -->|richtig| F[✅ bestätigt + angemeldet<br/>🎧 Willkommensmail + Gutschein]
    C -->|Zurück zur Anmeldung| G[keine Sitzung<br/>Anmelden führt wieder zum Code]
    G --> E
    D --> H{Profil vollständig?}
    F --> H
    H -->|nein| I[Name, Telefon, Adresse, AGB ergänzen]
    H -->|ja| J[🎸 Buchen]
    I --> J
```

## E-Mail-Bestätigung

- Code: 6 Ziffern, **15 min gültig**, höchstens 5 Versuche, höchstens 3 Mal neu anfordern.
- Pflicht, kein Überspringen: Die Registrierung gibt keine Sitzung aus. Erst `POST /api/auth/verify-email`
  mit dem richtigen Code meldet an.
- Anmelden mit richtigem Passwort, aber unbestätigter Adresse: 403 mit `verificationRequired`. Web und
  App zeigen den Code-Schritt. Ist der alte Code abgelaufen, schickt der Server einen neuen.
- Ein Refresh-Token eines unbestätigten Kontos wird abgelehnt, alle Sitzungen enden.
- Neue Adresse im Profil: Sie wartet als `pendingEmail`, der Code geht an sie. Bis er eingegeben ist,
  bleibt die alte Adresse gültig. „Abbrechen“ behält die alte.
- Ältere Konten, Apple-Konten und Google-Konten, die schon einmal bestätigt wurden, gelten als bestätigt.
- **Neues Google-Konto:** Der Server legt es unbestätigt an und schickt den Code. Der Browser kommt ohne
  Sitzung zurück (`#verificationPending=true&email=…`) und zeigt den Code-Schritt. Wer ihn nie eingibt,
  bekommt beim nächsten Google-Login wieder einen Code.
- **Admin:** Das Bootstrap-Konto braucht weder Profil noch AGB; es meldet sich nur mit E-Mail und Passwort an.

## Google & Apple

- **Google:** Anmeldung über den Browser, danach geht es zurück in Web oder App. Neue Konten bestätigen
  zuerst den Code aus der Mail (siehe oben).
- **Apple:** im Web als Popup, in der App nur auf dem iPhone (Apples eigenes Fenster). Der Server
  prüft Apples Token mit Apples öffentlichen Schlüsseln.
- Gibt es die Adresse schon als E-Mail-Konto, wird dieses Konto übernommen. Das alte Passwort gilt dann
  nicht mehr.
- Name und E-Mail kommen von Google bzw. Apple und sind im Profil nicht änderbar.
- Apple-Einrichtung: [Deployment, Schritt 8b](../deployment-hetzner.md#8b-apple-login).

## Passwort vergessen

Code per Mail (15 min gültig) → neues Passwort → Bestätigungsmail. Alle anderen Sitzungen werden
abgemeldet.
