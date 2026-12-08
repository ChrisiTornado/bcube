# Admin-Bereich

[← Übersicht](../README.md)

**Kurz:** Admins haben im Web und in der App einen eigenen Bereich. Dort pflegen sie Cubes und
Nutzer:innen, legen Gutscheine an, bearbeiten Meldungen und behalten die Schlösser im Blick. Jede
Änderung steht im Protokoll.

```mermaid
mindmap
  root((Admin))
    Cubes
      anlegen, Bilder, Preis
      Adresse + Pin auf der Karte
      Smartlock-ID, Zutrittshinweise
    Nutzer:innen
      ansehen, bearbeiten, löschen
      Zahlungen, Rückerstattung
    Buchungen
      Kalender, alle Codes
      stornieren
    Gutscheine
    Meldungen
      Fotos, Status
    Schlösser
      Nuki-Status, Akku
      Tür aus der Ferne öffnen
    Protokoll
      wer hat was geändert
```

| Bereich | Wozu |
|---|---|
| **Meldungen** | Was Kund:innen beim Check-in/-out melden, mit Fotos. Admins bekommen eine 🛠️ Mail. |
| **Schlösser** | Alle Nuki-Schlösser mit Status und den aktiven Codes. **Tür aus der Ferne öffnen**, wenn jemand vor der Tür steht und der Code nicht geht: nur mit Grund, der im Protokoll landet. Braucht ein Schloss mit Verbindung (Bridge/WLAN). Im Nuki-Testmodus wird nichts geöffnet. |
| **Protokoll** | Wer hat wann was geändert (Cubes, Nutzer:innen, Gutscheine, Storno). |

Der erste Admin wird beim Start aus `ADMIN_BOOTSTRAP_EMAIL` / `ADMIN_BOOTSTRAP_PASSWORD` angelegt.
