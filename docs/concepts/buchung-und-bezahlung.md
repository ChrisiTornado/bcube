# Buchung & Bezahlung

[← Übersicht](../README.md)

**Kurz:** Cube und Zeit im 15-Minuten-Raster wählen, Preis sehen, mit Stripe zahlen. Erst nach der
Zahlung ist die Buchung bestätigt und der Türcode wird angelegt. Gutscheine ziehen den Preis ab, eine
Rechnung gibt es als PDF.

## Ablauf

```mermaid
sequenceDiagram
    actor K as 🎸 Kund:in
    participant W as Web/App
    participant B as booking-service
    participant P as payment-service
    participant S as Stripe
    K->>W: Cube, Tag, Von–Bis
    W->>B: Buchung anlegen
    B-->>W: PENDING (15 min reserviert)
    W->>S: Karte / Apple Pay / Google Pay
    S-->>P: Webhook „bezahlt“
    P->>B: Zahlung ok
    B->>B: CONFIRMED + Türcode anlegen
    B-->>K: 🎸 Mail „Gebucht“ + 🧾 Beleg
```

## Zustände einer Buchung

```mermaid
stateDiagram-v2
    [*] --> PENDING: angelegt
    PENDING --> CONFIRMED: bezahlt (oder Gutschein deckt alles)
    PENDING --> FAILED: Zahlung fehlgeschlagen / 15 min abgelaufen
    CONFIRMED --> CANCELLED: Storno
    CONFIRMED --> DONE: Check-out oder Ende
    DONE --> [*]
```

## Regeln (alle vom Server)

| Regel | Wert |
|---|---|
| Zeitraster | 15 min |
| Frühestens buchbar | 60 min vor Beginn |
| Wie weit im Voraus | 12 Monate |
| Pause zwischen zwei Buchungen | 15 min (Reinigung, Übergabe) |
| Unbezahlt reserviert | 15 min |
| Storno ≥ 24 h vorher | 100 % zurück |
| Storno später | 50 % zurück |
| Check-in | ab 15 min vor Beginn |
| Check-out | bis 60 min nach Ende |

> ⚠️ Offen: Die AGB nennen 48 h. Code und AGB müssen noch angeglichen werden.

## Gutscheine & Rechnungen

- **Willkommensgutschein** nach der E-Mail-Bestätigung (mit Telefonnummer, einmal pro Nummer).
- Admins legen Gutscheine an (Betrag oder Prozent, Gültigkeit, Anzahl).
- Jede Zahlung bekommt eine **Rechnung (PDF)** mit Nummer, abrufbar bei der Buchung.
- Rückerstattungen laufen über Stripe zurück auf das Zahlungsmittel.

## Check-in & Check-out

Vor dem Betreten fragt die App: „Ist im Cube alles in Ordnung?“ Ein Problem wird mit Text und bis zu 3
Fotos gemeldet und landet als **Meldung** bei den Admins. Danach erscheint der Türcode. Ohne Netz siehe
[Zutritt & Offline](zutritt-offline.md).
