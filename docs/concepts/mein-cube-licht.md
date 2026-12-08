# Mein Cube – das Licht

[← Übersicht](../README.md)

**Kurz:** Im Cube hängt ein Govee-LED-Streifen. Jede:r stellt unter „Mein Cube“ Helligkeit und Weißton,
eine Farbe oder eine Szene ein. Der Server speichert das Profil am Konto und jede Änderung im Verlauf.
Später stellt der Cube das Licht beim Betreten von selbst ein.

```mermaid
flowchart LR
    U[Web / App: Mein Cube] -->|PUT /api/users/me/light-profile| P[(light_profiles<br/>1 Zeile pro Person)]
    U -.->|jede echte Änderung| H[(light_profile_changes<br/>Verlauf mit Quelle web/app)]
    P -.->|später: beim Check-in| PI[🍓 Raspberry Pi im Cube] --> G[💡 Govee-Streifen]
    H -.->|später| E[Empfehlungen<br/>„abends eher warm?“]
```

## Was man einstellen kann

| Modus | Werte |
|---|---|
| Weiß | Helligkeit 0–100 %, Farbtemperatur 2000–9000 K |
| Farbe | eine Farbe aus der Palette |
| Szene | Sonnenuntergang, Ozean, Wald, Lagerfeuer |

Die Bereiche kommen vom Server (`GET /api/users/light-rules`) und passen zum Streifen (Govee H6159).

## Speicherung

- **Eigene Tabellen**, nicht am User: `light_profiles` hält den aktuellen Stand, `light_profile_changes`
  den Verlauf. Gelöschte Konten nehmen beides mit.
- Gespeichert wird nur bei einer echten Änderung.
- Später pro Cube möglich (eine Spalte `studio_id` mehr).

## Noch offen

Der Streifen wird noch nicht angesteuert. Geplant ist der Raspberry Pi im Cube
([Anleitung](../raspberry-pi-setup.md)), der beim Check-in das Profil holt und es an Govee schickt.
