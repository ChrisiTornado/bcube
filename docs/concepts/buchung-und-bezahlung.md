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
    W->>P: nachfragen (/sync): P fragt Stripe selbst
    P->>B: Zahlung ok
    B->>B: CONFIRMED + Türcode anlegen
    B-->>K: 🎸 Mail „Gebucht“ + 🧾 Beleg
```

Im Web ist das ein Kasten: **Von** und **Bis** als Listen, die nur freie Zeiten zeigen (Buchungen
samt Pause und die Vorlaufzeit sind schon heraus). Ein Start setzt gleich die übliche Länge, Preis
und Gutschein stehen darunter, dann **Weiter zur Zahlung** und das Kartenformular. Nur Karte, Apple
Pay und Google Pay, keine Fremddienste wie Link oder Klarna.

Die Bestätigung hängt nicht am Webhook allein: Nach der Kartenzahlung fragt Web/App den
payment-service, der bei Stripe nachsieht. Ein Job prüft außerdem jede Minute die offenen Zahlungen
der letzten zwei Stunden.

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
| Pause zwischen zwei Buchungen | 15 min (im öffentlichen Kalender geblockt, in „Meine Buchungen“ steht die echte Zeit) |
| Unbezahlt reserviert | 15 min |
| Storno ≥ 24 h vorher | 100 % zurück |
| Storno später | 50 % zurück |
| Check-in und Türcode | ab 10 min vor Beginn |
| Check-out | bis 60 min nach Ende |


## Übergabe zwischen zwei Sessions

```mermaid
gantt
    dateFormat HH:mm
    axisFormat %H:%M
    section Buchung A
    Session 12:00–16:00      :a1, 12:00, 4h
    section Pause
    geblockt                 :crit, 16:00, 15m
    section Buchung B
    Check-in + Code          :active, 16:05, 10m
    Session ab 16:15         :16:15, 2h
```

- Nach Buchung A bleiben **5 Minuten**, in denen niemand Neues hineinkommt (16:00–16:05).
- Ab 16:05 kann B einchecken, und der Code öffnet die Tür.
- Eine längere Pause (z. B. 30 min) kostet bei jeder Buchung verkaufbare Zeit. Für einen Proberaum
  ist das nicht nötig. Der Server prüft beim Start, dass der Check-in-Vorlauf kürzer als die Pause ist.

## Gutscheine & Rechnungen

- **Willkommensgutschein** nach der E-Mail-Bestätigung (mit Telefonnummer, einmal pro Nummer).
- Admins legen Gutscheine an (Betrag oder Prozent, Gültigkeit, Anzahl).
- Jede Zahlung bekommt eine **Rechnung (PDF)** mit Nummer. Sie hängt an der Mail „Zahlungsbeleg“ (kommt zusammen mit der Buchungsbestätigung) und ist bei der Buchung abrufbar. Darauf: die
  Firma aus `INVOICE_*` (Name, Adresse, UID, Firmenbuch; fehlt etwas, warnt der payment-service beim
  Start), USt. mit `INVOICE_VAT_PERCENT` (20, oder 0 = Kleinunternehmerregelung mit Hinweis) und die
  echte Zahlungsart („Apple Pay (Visa •••• 4242)“).
- **Nach dem Löschen eines Kontos** bleiben Rechnungen gültig: Name und Rechnungsadresse werden vorher in
  die Zahlung kopiert (7 Jahre Aufbewahrung). Admins laden sie weiter herunter; die Kund:in hat das PDF
  aus der Mail.
- Rückerstattungen laufen über Stripe zurück auf das Zahlungsmittel.

## Check-in & Check-out

Vor dem Betreten fragt die App: „Ist im Cube alles in Ordnung?“ Ein Problem wird mit Text und bis zu 3
Fotos gemeldet und landet als **Meldung** bei den Admins. Danach erscheint der Türcode. Ohne Netz siehe
[Zutritt & Offline](zutritt-offline.md).
