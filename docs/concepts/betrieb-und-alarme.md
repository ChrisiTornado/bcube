# Betrieb & Alarme

[← Übersicht](../README.md)

**Kurz:** Was schiefgehen kann und wer davon erfährt. Was eine Person erledigen muss, kommt als
**⚠️ Alarm-Mail** an das Team. Der Rest regelt sich selbst (erneut versuchen, aufräumen) und steht nur im Log.

```mermaid
flowchart TD
    E[Etwas geht schief] --> S{Regelt es sich selbst?}
    S -->|ja| R[Erneut versuchen<br/>alle 2 min / beim Öffnen] --> OK([erledigt])
    S -->|nein, oder zu lange| A[⚠️ Alarm-Mail ans Team<br/>einmal je Fall, frühestens nach 6 h wieder]
    A --> P[Person kümmert sich:<br/>Schlösser-Seite, Stripe, Nuki-App]
    D[Dienst ganz weg] --> U[Uptime-Monitor von außen<br/>Mail/SMS]
```

## Die Alarme

| Alarm | Wann | Was tun |
|---|---|---|
| **Türcode fehlt** | Bezahlte Buchung, Nuki war nicht erreichbar, der Code fehlt seit 15 min (oder Beginn in < 2 h). Die Buchung bleibt bestätigt, der Code wird alle 2 min erneut angelegt. | Schloss online? Notfalls „Tür aus der Ferne öffnen“ auf der Schlösser-Seite. |
| **Alter Code hängt am Schloss** | Ein stornierter Code ließ sich 30 min lang nicht entfernen. | In der Nuki-App löschen. |
| **Rückerstattung fehlgeschlagen** | Stripe hat die Erstattung abgelehnt; das Storno gilt trotzdem. | In Stripe von Hand erstatten. |
| **Schloss-Batterie kritisch** | Prüfung alle 6 h. | Batterie tauschen, bevor Codes nicht mehr gehen. |

Empfänger: `ALERT_NOTIFY_EMAILS`, sonst `INCIDENT_NOTIFY_EMAILS`, sonst alle Admins. Meldungen von
Kund:innen (🛠️ Mail) laufen extra, siehe [Admin](admin.md).

## Ist der ganze Dienst weg?

Ein Dienst, der nicht läuft, kann keine Mail schicken. Dafür braucht es einen **Monitor von außen**
(z. B. UptimeRobot oder Better Stack, kostenlos). Er ruft jede Minute
`https://<domain>/api/.../actuator/health` und die Startseite ab und meldet sich per Mail/SMS. In
Kubernetes startet ein abgestürzter Dienst ohnehin neu; der Monitor fängt alles ab, was danach noch
fehlt (Server weg, Zertifikat abgelaufen, DNS).

## Fernöffnung

Admins können auf der Schlösser-Seite (Web und App) eine Tür sofort öffnen, z. B. wenn jemand
davorsteht und der Code nicht geht. Ein **Grund** ist Pflicht und landet im Protokoll. Das braucht ein
Schloss mit Verbindung (Bridge/WLAN). Im Nuki-Testmodus wird nichts geöffnet, das wird auch so angezeigt.

## Push-Nachrichten (noch nicht)

Heute: Erinnerungen **lokal** in der App, alles Unerwartete per **Mail**. Push wäre schneller für:

| Für wen | Was |
|---|---|
| Kund:innen | Storno durch bcube, Türcode doch noch fertig, freier Slot |
| Admins | Alarme oben, neue Meldung |

**Was dafür nötig ist:** ein Firebase-Projekt (Android und iOS), ein APNs-Schlüssel aus dem Apple
Developer Account, dann `firebase_messaging` in der App (Token beim Anmelden an den user-service), eine
Tabelle für Geräte-Tokens und ein Sender über die FCM-HTTP-v1-API im user-service. Er hängt sich an die
bestehenden Mails: wer eine Mail bekommt, bekommt zusätzlich einen Push. Ohne Firebase-Projekt lässt
sich das nicht ehrlich testen, darum ist es noch nicht eingebaut.
