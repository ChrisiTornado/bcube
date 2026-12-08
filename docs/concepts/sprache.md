# Sprache

[← Übersicht](../README.md)

**Kurz:** bcube spricht Deutsch (Standard) und Englisch. Die Wahl hängt **am Konto**: Wer im Web
auf Englisch stellt, hat die App und die Mails auch auf Englisch. Gäste wählen im Web oben rechts,
in der App gilt die Gerätesprache.

```mermaid
flowchart LR
    W[🌐 Web: Profil → Sprache] -->|PUT /api/users/me/language| S[(Konto: language = en)]
    A[📱 App: Einstellungen → Sprache] -->|PUT /api/users/me/language| S
    S -->|beim Anmelden / Profil laden| W2[Web stellt um]
    S -->|beim Anmelden / Profil laden| A2[App stellt um]
    S --> M[✉️ Mails auf Englisch]
```

- **Bei der Registrierung** übernimmt das Konto die Sprache, in der man sich anmeldet.
- **Danach ändert nur die bewusste Wahl** die Sprache, nicht das Gerät, mit dem man sich anmeldet.
- Fehlermeldungen des Servers kommen in der Sprache der Anfrage (`Accept-Language`).

## Wo die Texte liegen

| Teil | Datei |
|---|---|
| Web | Texte im Code (`i18n`), Englisch in `bcube-web/src/assets/i18n/en.json` |
| App | `bcube-app/lib/l10n/app_de.arb`, `app_en.arb` |
| Server-Meldungen | `libs/bcube-security/src/main/resources/bcube/messages-en.tsv` |
| Mails | `templates/email/*.html` (Deutsch) und `templates/email/en/` |

Neue Texte brauchen immer beide Sprachen.
