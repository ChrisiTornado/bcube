# Architektur

[← Übersicht](../README.md)

**Kurz:** Fünf kleine Spring-Boot-Dienste, jeder mit eigener Datenbank. Web (Angular) und App
(Flutter) sprechen nur über `/api/...` mit ihnen. Ein Proxy (lokal nginx, live die Kubernetes-Ingress)
leitet jede Anfrage an den richtigen Dienst.

```mermaid
flowchart TB
    subgraph Clients
        WEB[🌐 Web – Angular]
        APP[📱 App – Flutter iOS/Android]
    end
    WEB & APP --> P{{Proxy / Ingress}}
    P -->|/api/auth, /api/users| US[user-service]
    P -->|/api/studios| SS[studio-service]
    P -->|/api/bookings| BS[booking-service]
    P -->|/api/payments| PS[payment-service]
    BS -->|intern| AS[access-service]
    BS --> US & SS & PS
    PS --> US
    AS --> NUKI[(Nuki)]
    PS --> STRIPE[(Stripe)]
    US --> MAIL[(Gmail SMTP)]
    US & SS & BS & PS & AS --> DB[(PostgreSQL<br/>je Dienst eine DB)]
```

| Dienst | Aufgabe |
|---|---|
| **user-service** | Konten, Anmeldung (E-Mail, Google, Apple), Tokens, alle Mails, Lichtprofile |
| **studio-service** | Cubes: Adresse, Preis, Bilder, Ausstattung |
| **booking-service** | Buchungen, Storno, Check-in/-out, Meldungen, Erinnerungsmails, die Buchungsregeln |
| **payment-service** | Stripe, Gutscheine, Rechnungen (PDF), Rückerstattungen |
| **access-service** | Türcodes am Nuki-Schloss. Nur intern erreichbar. |

## Grundregeln

- **Regeln kommen vom Server.** Web und App lesen z. B. `GET /api/bookings/rules` und halten keine
  eigene Kopie.
- **Web = App.** Jede Funktion gibt es in beiden. Die App kann zusätzlich offline einchecken.
- **Dienste reden intern** mit einem geheimen Schlüssel (`X-Internal-Key`), nie über die
  öffentlichen Wege.

## Läuft wo?

- **Lokal:** `docker compose up` (alle Dienste, Postgres, Web auf `:4200`).
- **Live:** Hetzner, k3s-Kubernetes, siehe [Deployment](../deployment-hetzner.md).
