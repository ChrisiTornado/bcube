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
    W->>S: zahlt auf Stripes Seite oder mit gespeicherter Karte
    S-->>P: Webhook „bezahlt“
    W->>P: nachfragen (/sync): P fragt Stripe selbst
    P->>B: Zahlung ok
    B->>B: CONFIRMED + Türcode anlegen
    B-->>K: 🎸 Mail „Gebucht“ + 🧾 Beleg
```

Im Web ist das ein Kasten: **Von** und **Bis** als Listen, die nur freie Zeiten zeigen (Buchungen
samt Pause und die Vorlaufzeit sind schon heraus). Ein Start setzt gleich die übliche Länge, Preis
und Gutschein stehen darunter, dann **Weiter zur Zahlung**. Die Kartendaten werden nie auf unserer
Seite eingegeben: Beim ersten Mal geht es auf die Zahlungsseite von Stripe, dort kann man die Karte
speichern. Danach zahlt ein Knopf direkt mit der gespeicherten Karte („Andere Karte verwenden“ führt
wieder zu Stripe). Nur Karte, Apple Pay und Google Pay, keine Fremddienste wie Link oder Klarna.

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
| Storno ≥ 48 h vorher | 100 % zurück |
| Storno 48–24 h vorher | 50 % zurück |
| Storno unter 24 h | keine Erstattung |
| Türcode per Mail und in Web/App | ab 60 min vor Beginn |
| Code öffnet die Tür | ab Beginn |
| Check-in | wird fällig, sobald der Code an der Tür eingegeben wurde |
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
    Code gilt, Check-in      :active, 16:15, 10m
    Session ab 16:15         :16:15, 2h
```

- Der Code von B öffnet die Tür erst ab Beginn (16:15). Die Pause gehört der Übergabe.

## Gutscheine & Rechnungen

- **Willkommensgutschein** nach der E-Mail-Bestätigung (mit Telefonnummer, einmal pro Nummer).
- Admins legen Gutscheine an (Betrag oder Prozent, Gültigkeit, Anzahl). Deckt ein Gutschein die ganze
  Buchung, wird immer eine Karte geprüft (ohne Abbuchung), gegen wiederholtes Einlösen.
- Die **Rechnung (PDF)** mit Nummer entsteht **erst nach dem Besuch**: beim Auschecken (sonst, wenn das Check-out-Fenster zu ist) bzw. nach einem Storno mit einbehaltenem Betrag. Sie kommt per eigener Mail und ist dann bei der Buchung abrufbar. Der Zahlungsbeleg kommt weiter sofort, ohne Rechnung. Darauf: die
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
