# Sicherheit

[← Übersicht](../README.md)

**Kurz:** Nach der Anmeldung gibt es ein kurzlebiges, signiertes Token und ein Refresh-Token zum
Erneuern. Jeder Dienst prüft das Token selbst. Dienste untereinander nutzen einen geheimen internen
Schlüssel. Türcodes sind verschlüsselt gespeichert.

```mermaid
sequenceDiagram
    participant C as Web/App
    participant U as user-service
    participant X as anderer Dienst
    C->>U: Anmelden
    U-->>C: Token (RS256, kurz gültig) + Refresh-Token
    C->>X: Anfrage mit Token
    X->>X: Signatur prüfen (öffentlicher Schlüssel)
    Note over C,U: Token abgelaufen?
    C->>U: Refresh-Token (nur einmal nutzbar)
    U-->>C: neues Token + neues Refresh-Token
```

| Baustein | Wie |
|---|---|
| Tokens | RS256 signiert. Nur der user-service hat den privaten Schlüssel. |
| Refresh-Token | Im Web als HttpOnly-Cookie, in der App im Schlüsselbund. Jedes Token gilt nur einmal. Abmelden beendet alle Sitzungen. |
| Rollen | `USER` und `ADMIN`. `/api/admin/**` nur für Admins. |
| Intern | `X-Internal-Key`. Der access-service ist von außen gar nicht erreichbar. |
| Bremsen | Begrenzte Versuche für Login, Codes und Neuversand. Schutz pro IP beim Buchen. |
| Daten | Türcodes AES-verschlüsselt. Passwörter und Codes nur als bcrypt-Hash. |
| Web | Strenge Content-Security-Policy in `bcube-web/nginx.conf`. |

Die gemeinsame Bibliothek dafür: [`bcube-security`](../../bcube-services/libs/bcube-security/README.md).
