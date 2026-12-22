# Web: Desktop- und Handy-Ansicht

[← Übersicht](../README.md)

**Kurz:** Die Web-App hat pro Seite **zwei Ansichten**: die Desktop-Ansicht (unverändert) und eine
eigene Handy-Ansicht. Welche erscheint, entscheidet die Fensterbreite: **bis 800 px** Handy, darüber
Desktop. Dreht man ein Tablet oder zieht das Fenster auf, wechselt die Seite live.

```mermaid
flowchart LR
    R[Route /studios] --> H[ResponsiveViewComponent]
    V[ViewportService<br/>matchMedia 800 px] --> H
    H -->|breit| D[StudiosViewComponent<br/>Desktop]
    H -->|schmal| M[StudiosViewMobileComponent<br/>Handy]
    M -.erbt Logik.-> D
```

## So ist es gebaut

| Baustein | Ort | Aufgabe |
|---|---|---|
| `ViewportService` | `core/viewport/` | Ein Signal `isMobile` für die ganze App (eine Media-Query, `MOBILE_MAX_WIDTH = 800`). |
| `responsiveRoute()` | `core/viewport/` | Route mit zwei lazy geladenen Ansichten. Jede Ansicht wird nur geladen, wenn sie gebraucht wird. |
| `ResponsiveViewComponent` | `core/viewport/` | Zeigt je nach Signal die eine oder andere Ansicht, ohne eigenes Element im Layout. |
| `*.mobile.component.*` | neben der Desktop-Seite | Handy-Ansicht: `ts` (erbt), `html`, `css`. |
| `styles/_mobile.scss` | `src/styles/` | Gemeinsame Handy-Bausteine (`m-page`, `m-card`, `m-list`, `m-actions`, `m-chips`). |

```ts
{
  path: 'studios',
  ...responsiveRoute({
    desktop: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent),
    mobile: () => import('@features/studios/studios-view/studios-view.mobile.component').then(m => m.StudiosViewMobileComponent)
  })
}
```

## Regeln

- **Die Desktop-Ansicht bleibt, wie sie ist.** Neue Handy-Ansichten kommen daneben, nicht dafür in sie hinein.
- **Logik gibt es einmal.** Die Handy-Klasse `extends` die Desktop-Klasse; Laden, Filtern, Speichern,
  Navigation bleiben dort. Die Handy-Ansicht bringt nur Template und Styles mit. Darum ändert sich ein
  Verhalten immer an einer Stelle.
- **Kein OnPush-Wrapper.** `ResponsiveViewComponent` ist bewusst nicht `OnPush`: Sonst würden Seiten darin
  nach einer HTTP-Antwort nicht neu gezeichnet und der Spinner bliebe stehen (Test dazu in `responsive-view.component.spec.ts`).
- **Template teilen oder eigenes schreiben.** Wo die Seite schon einspaltig ist (Formulare, Einstellungen),
  zeigt die Handy-Ansicht auf das Desktop-Template (`templateUrl`) und ändert nur das CSS. Wo sich der Aufbau
  ändert (Tabelle → Karten, Liste + Karte → Tabs), bekommt sie ein eigenes `*.mobile.component.html`.
- **Styles:** Handy-CSS lädt bei Bedarf das Desktop-CSS mit (`styleUrls: [desktop, mobile]`) und überschreibt
  nur den Aufbau. Werte kommen wie überall aus den Tokens.
- **Geerbtes Desktop-CSS prüfen:** Wer `styleUrls: [desktop, mobile]` nutzt, erbt auch Regeln wie `align-items: start`
  (Karten schrumpfen auf ihren Inhalt) oder `:host { height: 100% }` (Inhalt läuft über, das untere Padding fehlt, die
  letzten Einträge liegen unter der Tab-Leiste). Die Handy-CSS setzt dann `align-items: stretch` bzw. `height: auto`.
  Seiten in der Handy-Hülle schrumpfen nie (`.m-content > app-responsive-view > *`).
- **Handy heißt Daumen:** Tippflächen mindestens `--m-touch` (3 rem), Eingaben mit 16 px (sonst zoomt iOS),
  die Hauptaktion klebt unten (`.m-actions`), Navigation ist die untere Leiste.
- **Texte:** Dieselben deutschen Texte wie in der Desktop-Ansicht verwenden, dann gilt die vorhandene
  englische Übersetzung. Neue Texte kommen mit `ng extract-i18n --format json` und einem Eintrag in `en.json`.
  Bei gleichem Wort mit anderer Bedeutung (z. B. „Karte“ = Landkarte vs. Zahlkarte) eine Bedeutung angeben:
  `i18n="map view|…"`.

## Was es gibt

| Bereich | Handy-Ansicht |
|---|---|
| Rahmen | `UserShellMobileComponent` (schmale Kopfzeile, untere Tab-Leiste), `AdminShellMobileComponent` (drei Tabs + „Mehr“-Blatt) |
| Cubes | Liste als Karten, Karte als zweiter Tab (der zuletzt offene Tab wird gemerkt); Fotos als Wischgalerie (`SwipeGalleryComponent`: Zähler, Punkte, „Wischen“-Hinweis); Detail mit Buchung als ein Block, Kalender mit Punkten statt Zeiten (darunter „Belegt …“ oder „Alle Zeiten frei“) und „Jetzt buchen“ unten |
| Buchungen | Karten statt Tabelle, Filter eingeklappt; Kalender mit Punkten für Tage mit Sessions (orange = bevorstehend, grau = erledigt; Web und Handy) und Tageskarten; Details mit Zutritt zuerst |
| Profil | Einstellungen als Liste, Karten und Sprache als Blatt von unten |
| Anmeldung | `AuthContainerMobileComponent` (ohne Kartenrahmen) für Login, Registrierung, Passwort, Codes |
| Admin | Nutzer, Gutscheine, Zahlungen als Karten; Meldungen, Schlösser, Protokoll einspaltig |
| Dialoge | Auf dem Handy volle Breite (`[breakpoints]="{ '800px': '100vw' }"`) |

## Eine neue Seite

1. Desktop-Seite wie gewohnt bauen.
2. `<seite>.mobile.component.ts` anlegen: `extends` die Desktop-Klasse, gleiche `imports` und `providers`.
3. Template (eigenes oder geteiltes) und CSS schreiben.
4. In `app.routes.ts` `loadComponent` durch `...responsiveRoute({ desktop, mobile })` ersetzen.
