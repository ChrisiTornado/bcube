# Raspberry Pi 5 für das Studio einrichten (SD-Karte → NVMe-SSD)

Der Pi steht später im Cube und steuert das Licht. Er merkt sich, welche Einstellungen die
Nutzer wählen, damit die Masterarbeit daraus Empfehlungen ableiten kann. Diese Anleitung
macht nur den **Grundaufbau**: ein sauberes, sicheres System, das von der SSD startet und das du
aus der Ferne erreichst. Die Lichtsteuerung selbst kommt danach (siehe „Wie es weitergeht“).

Ablauf: zuerst von der **microSD-Karte** starten, das System aktualisieren, die **NVMe-SSD**
einbauen, das System auf die SSD kopieren, auf SSD-Start umstellen, die SD-Karte entfernen.

**Zeitbedarf:** etwa 1–1,5 Stunden.

---

## 0. Was du brauchst

| Teil | Hinweis |
|---|---|
| Raspberry Pi 5 (4 oder 8 GB) | 8 GB, wenn später Datenbank/Analyse auf dem Pi laufen soll |
| **Offizielles 27-W-Netzteil** (USB-C, 5 V / 5 A) | Mit schwächeren Netzteilen drosselt der Pi oder die SSD fällt aus |
| Aktiver Kühler (offizieller „Active Cooler“) | Im Dauerbetrieb im Cube wichtig |
| M.2-Adapter für PCIe | z. B. **Raspberry Pi M.2 HAT+** oder ein NVMe-Base-Board; mit Flachbandkabel |
| NVMe-SSD (M.2, M-Key) | Größe passend zum Adapter (meist 2230 oder 2242), 128–256 GB reichen |
| microSD-Karte, 16 GB oder mehr | nur für den ersten Start |
| Gehäuse, in das Adapter und Kühler passen | |
| Netzwerkkabel (empfohlen) oder WLAN | Im Studio ist Kabel stabiler |
| Mac mit SD-Kartenleser | für den Raspberry Pi Imager |

## 1. SD-Karte beschreiben

1. Auf dem Mac den **Raspberry Pi Imager** installieren: `brew install --cask raspberry-pi-imager`
   (oder von raspberrypi.com).
2. Im Imager wählen:
   - **Gerät:** Raspberry Pi 5
   - **Betriebssystem:** Raspberry Pi OS (other) → **Raspberry Pi OS Lite (64-bit)**.
     Lite hat keine grafische Oberfläche: Der Pi läuft ohne Bildschirm, du arbeitest per SSH.
   - **Speicher:** die SD-Karte
3. **Einstellungen anpassen** (OS-Customisation) – das spart Bildschirm und Tastatur:
   - Hostname: z. B. `bcube-pi-studio1` (einer pro Cube, mit der Cube-Nummer)
   - Benutzername und ein starkes Passwort (in den Passwortmanager)
   - WLAN nur, wenn kein Kabel möglich ist; WLAN-Land **AT**
   - Zeitzone **Europe/Vienna**, Tastatur `de`
   - Reiter **Dienste:** **SSH aktivieren** → „Nur Authentifizierung über öffentliche Schlüssel“,
     deinen öffentlichen Schlüssel einfügen (`cat ~/.ssh/id_ed25519.pub`)
4. Schreiben und warten, bis der Imager fertig ist und die Karte prüft.

## 2. Erster Start

1. SD-Karte in den Pi, Netzwerkkabel anstecken, **zuletzt** das Netzteil.
2. 1–2 Minuten warten, dann vom Mac:
   ```bash
   ping bcube-pi-studio1.local
   ssh <benutzer>@bcube-pi-studio1.local
   ```
   Klappt `.local` nicht, findest du die IP im Router (Geräteliste) und verbindest dich mit
   `ssh <benutzer>@<ip>`.

- [ ] **Prüfung:** Du bist per SSH auf dem Pi, ohne ein Passwort einzugeben.

## 3. System aktualisieren

Auf dem Pi:

```bash
sudo apt update && sudo apt full-upgrade -y
sudo rpi-eeprom-update -a        # Firmware (Bootloader) auf den neuesten Stand
sudo reboot
```

Der aktuelle Bootloader ist wichtig: Erst er kann zuverlässig von NVMe starten.

- [ ] **Prüfung:** Nach dem Neustart wieder per SSH verbunden;
  `vcgencmd get_throttled` gibt `throttled=0x0` aus (kein Spannungsproblem).

## 4. SSD einbauen

1. `sudo poweroff`, warten bis die grüne LED aus ist, **Netzteil abziehen**.
2. Den M.2-Adapter nach seiner Anleitung montieren:
   - Das Flachbandkabel kommt in den **PCIe-Anschluss** am Rand des Pi 5 (der schmale Stecker mit
     Klappverriegelung). Kontakte in die richtige Richtung, Verriegelung zu.
   - SSD einstecken und festschrauben.
   - Der Kühler bleibt darunter bzw. daneben, je nach Adapter.
3. SD-Karte **drin lassen**, Netzteil wieder anstecken, per SSH verbinden.
4. Prüfen, ob die SSD erkannt wird:
   ```bash
   lsblk                     # es muss ein Gerät nvme0n1 geben
   ```
   Fehlt `nvme0n1` bei einem Adapter, der nicht der offizielle M.2 HAT+ ist, schalte den
   PCIe-Anschluss ein und starte neu:
   ```bash
   echo "dtparam=pciex1" | sudo tee -a /boot/firmware/config.txt
   sudo reboot
   ```

- [ ] **Prüfung:** `lsblk` zeigt `nvme0n1` mit der Größe deiner SSD.

## 5. System auf die SSD kopieren

Du klonst das laufende System von der SD-Karte auf die SSD. Das geht direkt auf dem Pi mit
`rpi-clone` (kopiert Dateien und passt die Startkonfiguration an):

```bash
sudo apt install -y git
git clone https://github.com/geerlingguy/rpi-clone.git
cd rpi-clone && sudo cp rpi-clone rpi-clone-setup /usr/local/sbin && cd ..
sudo rpi-clone nvme0n1
```

`rpi-clone` fragt, ob es die SSD neu partitionieren und formatieren darf: mit `yes` bestätigen.
**Alles, was vorher auf der SSD war, ist danach weg.** Beim Label kannst du einfach Enter drücken.

> **Alternative ohne Klonen:** Hast du ein USB-NVMe-Gehäuse, kannst du die SSD auch direkt am Mac
> mit dem Raspberry Pi Imager beschreiben (gleiche Einstellungen wie in Schritt 1) und dann
> einbauen. Dann entfällt dieser Schritt, und du richtest Schritt 3 auf der SSD noch einmal ein.

- [ ] **Prüfung:** `rpi-clone` endet ohne Fehler; `lsblk` zeigt jetzt `nvme0n1p1` und `nvme0n1p2`.

## 6. Von der SSD starten

Startreihenfolge so setzen, dass der Pi zuerst die SSD versucht:

```bash
sudo rpi-eeprom-config --edit
```

Im Editor die Zeile `BOOT_ORDER` setzen (oder hinzufügen):

```
BOOT_ORDER=0xf416
```

Die Ziffern werden **von rechts** gelesen: `6` = NVMe, `1` = SD-Karte, `4` = USB, `f` = von vorn
versuchen. So startet der Pi von der SSD und fällt auf die SD-Karte zurück, falls die SSD fehlt.
Speichern (bei `nano`: Strg+O, Enter, Strg+X); die Änderung wird beim Neustart übernommen.

Dasselbe geht auch per Menü: `sudo raspi-config` → **Advanced Options → Boot Order → NVMe/USB Boot**.

```bash
sudo poweroff
```

Netzteil ab, **SD-Karte herausnehmen**, Netzteil wieder an.

- [ ] **Prüfung:** Per SSH verbunden; `findmnt /` zeigt `/dev/nvme0n1p2` als Quelle.
- [ ] **Prüfung:** `df -h /` zeigt die Größe der SSD (nicht die der SD-Karte).

Die SD-Karte bewahrst du als Notfall-System auf.

## 7. Absichern

```bash
# Nur Schlüssel-Login per SSH (der Imager hat das meist schon so gesetzt)
sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart ssh

# Firewall: nur SSH herein
sudo apt install -y ufw
sudo ufw allow OpenSSH
sudo ufw enable

# Sicherheitsupdates automatisch einspielen
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades     # "Ja"
```

- [ ] **Prüfung:** `sudo ufw status` zeigt `active` und OpenSSH erlaubt; eine zweite SSH-Sitzung
  funktioniert weiterhin (erst danach die erste schließen).

## 8. Fernzugriff ins Studio

Im Cube steckt der Pi in einem fremden Netz (Router des Standorts), meist ohne Portfreigabe.
Am einfachsten ist ein VPN wie **Tailscale**: Der Pi baut die Verbindung selbst nach außen auf,
am Router musst du nichts einstellen.

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh
```

Den angezeigten Link öffnen, mit deinem Tailscale-Konto anmelden. Danach erreichst du den Pi von
überall mit `ssh <benutzer>@bcube-pi-studio1` (Tailscale auch am Mac installieren).

- [ ] **Prüfung:** Mac im Handy-Hotspot (also nicht im selben Netz): `ssh` zum Pi klappt.

## 9. Gesundheit prüfen

| Befehl | Gut ist |
|---|---|
| `vcgencmd measure_temp` | unter ~70 °C im Leerlauf |
| `vcgencmd get_throttled` | `throttled=0x0` |
| `findmnt /` | `/dev/nvme0n1p2` |
| `sudo rpi-eeprom-update` | „up to date“ |
| `uptime` | läuft seit dem letzten geplanten Neustart |

## Wenn etwas nicht klappt

| Problem | Lösung |
|---|---|
| `nvme0n1` fehlt | Kabel falsch herum oder nicht ganz eingerastet; `dtparam=pciex1` (Schritt 4); `dmesg \| grep -i pcie` zeigt Fehler |
| Startet nicht von der SSD | Bootloader veraltet → SD-Karte rein, Schritt 3 und 6 wiederholen; `sudo rpi-eeprom-config` zeigt die aktuelle `BOOT_ORDER` |
| Pi startet neu oder SSD verschwindet | Netzteil zu schwach → offizielles 27-W-Netzteil |
| `.local` wird nicht gefunden | IP im Router nachsehen; manche Netze blockieren mDNS |
| SSH „Permission denied (publickey)“ | Falscher Schlüssel; im Imager den richtigen `.pub` eintragen und neu schreiben |

---

## Wie es weitergeht (Lichtsteuerung)

Das kommt als eigene Anleitung, wenn der Grundaufbau steht. Damit du beim Hardware-Kauf schon
richtig planst:

- **Was der Pi steuern muss:** Die App und das Web speichern unter „Mein Cube“ ein Lichtprofil:
  `brightness` (0–100), `mode` (`white`, `color`, `scene`), `colorTem` (Kelvin, im Weiß-Modus),
  `color` (RGB) und `scene` (`sunset`, `ocean`, `forest`, `campfire`). Diese Werte muss der Pi
  auf den LED-Streifen bringen.
- **Wie er an die Daten kommt:** Der Pi fragt die bcube-API **von sich aus** über HTTPS ab
  (z. B. beim Einchecken einer Buchung). Er braucht keine eingehenden Verbindungen und keine
  Portfreigabe. Dafür bekommt er später einen eigenen Geräte-Schlüssel, nicht das Konto eines
  Nutzers.
- **Was er für die Masterarbeit aufzeichnet:** jede Änderung (Zeit, Cube, Buchung, Profilwerte),
  zuerst lokal auf der SSD (z. B. SQLite), dann gesammelt an den Server. Personenbezogene Daten
  dabei so sparsam wie möglich: die Buchungs-ID statt Name oder E-Mail.
- **Hardware für das Licht** (Entscheidung steht noch aus):
  - adressierbarer LED-Streifen (WS2812/SK6812) direkt an einem GPIO, mit Pegelwandler und
    eigenem 5-V-Netzteil für den Streifen,
  - oder ein fertiger WLAN-Controller (z. B. mit WLED), den der Pi im lokalen Netz anspricht,
  - oder DMX über einen USB-DMX-Adapter, falls Studiolicht dazukommt.
- **Software:** ein kleiner Dienst (z. B. Python) als `systemd`-Service, der beim Start
  automatisch läuft und sich nach einem Absturz selbst neu startet.
