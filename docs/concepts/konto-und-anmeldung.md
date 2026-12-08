# Konto & Anmeldung

[← Übersicht](../README.md)

**Kurz:** Drei Wege hinein: E-Mail mit Passwort, Google oder Apple. Wer sich per E-Mail
registriert, bestätigt die Adresse mit einem 6-stelligen Code aus der Mail. Erst dann ist Buchen
möglich. Fehlen Name, Telefon, Adresse oder die AGB, fragt Web oder App danach.

```mermaid
flowchart TD
    A[Registrieren] --> B{Wie?}
    B -->|E-Mail| C[Konto angelegt<br/>✉️ Code per Mail]
    B -->|Google / Apple| D[Konto angelegt<br/>Adresse schon bestätigt]
    C --> E[Code eingeben]
    E -->|richtig| F[✅ bestätigt<br/>🎧 Willkommensmail + Gutschein]
    C -->|„Später“| G[Cubes ansehen<br/>Buchen gesperrt]
    G --> E
    D --> H{Profil vollständig?}
    F --> H
    H -->|nein| I[Name, Telefon, Adresse, AGB ergänzen]
    H -->|ja| J[🎸 Buchen]
    I --> J
```

## E-Mail-Bestätigung

- Code: 6 Ziffern, **24 h gültig**, höchstens 5 Versuche, höchstens 3 Mal neu anfordern.
- Wer „Später“ wählt, kann stöbern. Buchen lehnt der Server ab (403), bis der Code eingegeben ist.
- Wer die Adresse im Profil ändert, bestätigt die neue genauso.
- Ältere Konten und Google/Apple-Konten gelten als bestätigt.

## Google & Apple

- **Google:** Anmeldung über den Browser, danach geht es zurück in Web oder App.
- **Apple:** im Web als Popup, in der App nur auf dem iPhone (Apples eigenes Fenster). Der Server
  prüft Apples Token mit Apples öffentlichen Schlüsseln.
- Gibt es die Adresse schon als E-Mail-Konto, wird dieses Konto übernommen. Das alte Passwort gilt dann
  nicht mehr.
- Name und E-Mail kommen von Google bzw. Apple und sind im Profil nicht änderbar.
- Apple-Einrichtung: [Deployment, Schritt 8b](../deployment-hetzner.md#8b-apple-login).

## Passwort vergessen

Code per Mail (15 min gültig) → neues Passwort → Bestätigungsmail. Alle anderen Sitzungen werden
abgemeldet.
