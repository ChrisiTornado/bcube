# Zutritt mit Nuki – auch ohne Netz

[← Übersicht](../README.md)

**Kurz:** Jede Buchung hat einen eigenen Türcode. Das Nuki-Keypad kennt ihn schon vorher und braucht
selbst kein Internet. Die App lädt den Code ein paar Stunden vor Beginn und speichert ihn auf dem
Handy. Vor der Tür reicht also das Handy, auch ohne Empfang.

## Wie ein Code entsteht

```mermaid
sequenceDiagram
    participant B as booking-service
    participant A as access-service
    participant N as Nuki (Cloud)
    participant K as 🚪 Keypad am Cube
    B->>A: Buchung bezahlt → Code anlegen
    A->>A: 6-stelliger Code, verschlüsselt gespeichert
    A->>N: Code + Zeitfenster der Buchung
    N-->>K: Code liegt auf dem Schloss
    Note over K: Ab jetzt kein Internet mehr nötig
```

- Der Code öffnet die Tür **von Beginn bis zum Ende** der Buchung.
- Nach einem Storno wird er gelöscht, nach dem Ende räumt ein Job ihn auf.
- **Nuki kurz nicht erreichbar?** Die bezahlte Buchung bleibt bestätigt. Der Code wird alle 2 Minuten
  (und beim Öffnen der Buchung) erneut angelegt; bis dahin steht „Dein Türcode wird gerade erstellt“.
  Fehlt er nach 15 min (oder kurz vor Beginn), bekommt das Team eine Alarm-Mail
  ([Betrieb & Alarme](betrieb-und-alarme.md)).
- Admins sehen alle Codes. Kund:innen bekommen ihren **1 Stunde vor Beginn** per E-Mail und sehen ihn
  ab dann in Web und App. Der Check-in („Alles in Ordnung?“) ist davon unabhängig.

## Check-in nach der Code-Eingabe

- Ein Job im booking-service liest alle 30 s das Nuki-Protokoll. Wurde der Code am Keypad eingegeben,
  merkt er sich die Zeit (`doorEntryAt`).
- Web und App fragen alle 15 s nach (`GET /api/bookings/visit/pending`) und legen den Check-in über
  alles. Er lässt sich nicht schließen. Nach dem Absenden steht die Buchung auf **Aktiv**.
- Ist die Zeit um, erscheint genauso der Check-out (60 min lang).
- **Meldet das Schloss nichts** (offline), gibt es ab 10 min nach Beginn den Button „Einchecken“ in
  den Buchungsdetails.
- Das Protokoll braucht ein Schloss mit WLAN oder Bridge. Mit `NUKI_MOCK_ENABLED` gilt die Tür ab
  Beginn als geöffnet.

## Das Problem: schlechter Empfang vor der Tür

Den Code und den Check-in gibt es vom Server. Ohne Netz vor der Tür käme man an beides nicht heran.

## Die Lösung

```mermaid
timeline
    title Ein Buchungstag
    12 h vorher : App lädt den Code und speichert ihn (noch versteckt)
    1 h vorher  : Mail mit Türcode, Code erscheint in Web und App
    Beginn      : Der Code öffnet die Tür, nach der Eingabe erscheint der Check-in
    An der Tür (ohne Netz) : Code auf dem Handy, Check-in wird gemerkt
    Wieder Netz : App schickt den Check-in mit der echten Uhrzeit nach
```

1. **Code vorab aufs Handy.** Ab 12 Stunden vor Beginn bekommt die App den Code mit
   (`offlineAccessCode`) und legt ihn im geschützten App-Speicher ab. Angezeigt wird er ab 1 Stunde
   vor Beginn.
2. **Check-in ohne Netz.** Scheitert das Senden am fehlenden Netz, merkt sich die App den Bericht mit
   Uhrzeit und Fotos. Der gespeicherte Code bleibt sichtbar.
3. **Nachsenden.** Sobald wieder Netz da ist, schickt die App den Bericht mit `reportedAt`. Der
   Server übernimmt diese Zeit, wenn sie plausibel ist (nicht in der Zukunft, höchstens 24 h alt).
4. **Sichtbar offline.** Im Tab „Buchungen“ steht: „Dein Zutritt ist auf dem Handy“. Die
   Buchungsdetails funktionieren auch ohne Netz.
5. **Notfall.** Ein Admin öffnet aus der Ferne: Schlösser-Seite → „Tür aus der Ferne öffnen“, mit Grund
   fürs Protokoll. Eine Notfallnummer gehört aufs Schild an der Tür.

| Regel (vom Server) | Wert |
|---|---|
| Code aufs Handy ab | 12 h vor Beginn (`accessCodeOfflineHoursBefore`) |
| Code per Mail und sichtbar | 60 min vor Beginn (`accessCodeMinutesBefore`) |
| Code gilt ab | Beginn |
| Offline-Bericht nachsenden bis | 24 h danach (`offlineReportHours`) |

## Und WLAN vor der Tür?

Wir haben es bewusst **nicht** gemacht:

| Idee | Warum nicht |
|---|---|
| Gast-WLAN vor der Tür mit Tagespasswort | Ein Schritt mehr (WLAN suchen, Passwort tippen). Die Reichweite durch die Wand ist unsicher und jeder in der Nähe sieht das Netz. |
| Code nur per Mail | Mails werden weitergeleitet. Und offline lädt das Postfach auch nicht. |

**Später als Extra:** WLAN *im* Cube mit Tagespasswort, angezeigt neben dem Code. Der Raspberry Pi
könnte es täglich wechseln (siehe [Pi-Anleitung](../raspberry-pi-setup.md)).

## Wo im Code

- Server: `BookingRules.accessCodeOfflineFrom`, `BookingServiceImpl.getBookingById`
  (`offlineAccessCode`), `BookingVisitService.reportedTime`.
- App: `features/bookings/application/offline_access.dart` (Türkarte, Warteschlange, Sync),
  `condition_report_screen.dart` (Speichern ohne Netz), `booking_detail_screen.dart` (Offline-Ansicht).
- Das Web braucht das nicht: Wer im Browser ist, hat Netz.
