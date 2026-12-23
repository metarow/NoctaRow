---
titel: HiDPI, Skalierung und Monitore
teil_von: "[[README]]"
tags: [hidpi, skalierung, sway, kanshi, sddm, beamer, xwayland]
---

# 05 — HiDPI, Skalierung, Monitore

## Der Grundsatz: ganzzahlig ist der Sonderfall, nicht das Ziel

Sway kann fraktionale Skalierung (`scale 1.5`). Der Preis: **XWayland-Fenster
werden unscharf.** Xwayland kennt keine fraktionale Skalierung, Sway rendert
die Anwendung auf `1` und skaliert das Ergebnis hoch.

Bei Wayland-nativen Anwendungen ist fraktional inzwischen sauber (via
`wp_fractional_scale_v1`). In einer Schulungsumgebung mit LibreOffice, Zoom,
Legacy-Java-Tools ist XWayland aber garantiert im Spiel.

Das Yoga 920 hat ein Full-HD-Panel (die frühere 4K-Annahme war falsch).
Mit `scale 1.5` (→ 1280×720 logisch) ist es auf 13,9" gut lesbar,
`scale 1.25` war zu klein. Die XWayland-Unschärfe ist bewusst
akzeptiert.

| Panel | Auflösung | Empfehlung | Logisch |
|---|---|---|---|
| Yoga 920 | 1920×1080 @ 13,9" | `scale 1.5` | 1280×720 |
| Beamer | 1920×1080 | `scale 1` | 1920×1080 |
| Externer 27" WQHD | 2560×1440 | `scale 1` | 2560×1440 |

> [!note] scale 1 als Rückweg
> Ganzzahlig und ohne XWayland-Unschärfe, logische Größe entspricht exakt
> dem, was ein Beamer liefert, auf 13,9" aber klein. Kommt wieder infrage, falls eine
> Schulungsflotte mit viel Legacy-XWayland-Software Ziel wird (siehe
> README).

Panel-Variante feststellen:

```nu
swaymsg -t get_outputs
| from json
| select name make model current_mode.width current_mode.height scale
```

## Wo die Skalierung konfiguriert wird

Nach dem Schichtenmodell aus [[docs/01-erkenntnisse]]:

- **Image-Default** (`/usr/share/sway/config.d/70-output.conf`): bewusst
  konservativ, `output * scale 1`. Ein unbekanntes Gerät startet damit
  vielleicht mit winziger Schrift, aber es startet.
- **Maschinenspezifisch** (`/etc/sway/config.d/70-output.conf`): verdrängt den
  Default. Kommt aus atomic-logbook, `hosts/<id>/files/`.

Deployment auf dem Zielrechner:

```nu
cd ~/Projekte/atomic-logbook
scripts/apply-host.sh            # Unterschiede ansehen
scripts/apply-host.sh --apply
swaymsg reload
```

## Umgebungsvariablen — weniger ist mehr

> [!danger] Nicht setzen
> `GDK_SCALE`, `GDK_DPI_SCALE`, `QT_SCALE_FACTOR`,
> `QT_AUTO_SCREEN_SCALE_FACTOR`
>
> Unter Wayland handeln GTK4 und Qt6 die Skalierung direkt mit dem Compositor
> aus. Zusätzliche Faktoren multiplizieren sich und führen zu doppelt
> skalierten Fenstern. Das ist der häufigste HiDPI-Fehler und er kommt fast
> immer aus einer kopierten X11-Anleitung.

Was sinnvoll ist, wird im Build an **`/etc/sway/environment`** angehängt.
`/usr/share/sway/environment` existiert auf Fedora **nicht** und wird von
niemandem gelesen, siehe
[[docs/16-erkenntnisse-noctalia-container#`/usr/share/sway/environment` existiert bei Fedora nicht]].
Im Repo liegt der Inhalt als `overlay/usr/share/noctarow/environment.noctarow`
und wird angehängt, damit Fedoras Bestand erhalten bleibt:

```sh
# Qt: Wayland-Backend erzwingen, sonst fällt es auf XWayland zurück
QT_QPA_PLATFORM=wayland;xcb

# Cursor: Sway skaliert die Größe automatisch mit dem Output-Scale
XCURSOR_SIZE=24
XCURSOR_THEME=Adwaita

# Firefox/Chromium: Wayland-nativ
MOZ_ENABLE_WAYLAND=1
```

Bei `scale 2` wird aus `XCURSOR_SIZE=24` automatisch ein 48-Pixel-Cursor.
`XCURSOR_SIZE=48` zu setzen ist der zweithäufigste Fehler.

## Noctalia

Quickshell ist Qt6-basiert und folgt dem Compositor-Scale. Es sollte also
nichts zu tun sein.

> [!warning] Zu prüfen
> Noctalia v5 bringt eine eigene Skalierungseinstellung in seiner
> Konfiguration mit. Falls Panel und Widgets trotz `scale 1.5` in Sway
> immer noch zu groß aussehen, ist das der Grund — nicht Sway. Der Wert
> gehört dann auf `1`, weil Sway die Skalierung bereits erledigt.

## Mehrere Monitore: kanshi

Statisch in der Sway-Config zu skalieren funktioniert nur, solange sich nichts
ändert. Im Schulungsbetrieb hängt der Beamer mal dran, mal nicht.
**`kanshi`** löst das deklarativ und ist im Image enthalten.

`~/.config/kanshi/config` (Vorlage in atomic-logbook,
`hosts/lenovo-yoga-920-13ikb/files/home/.config/kanshi/config`):

```
profile mobil {
    output eDP-1 enable position 0,0 scale 1.5
}

profile beamer {
    output eDP-1 enable position 0,0 scale 1.5
    output HDMI-A-1 enable mode 1920x1080 position 1280,0 scale 1
}

profile schreibtisch {
    output "Ancor Communications Inc ASUS MX299 *" enable mode 2560x1080 position 0,0 scale 1
    output eDP-1 enable position 640,1080 scale 1.5
}
```

kanshi wählt beim Anstecken automatisch das passende Profil anhand der
angeschlossenen Ausgänge.

> [!caution] Spiegeln bei unterschiedlicher Skalierung
> Ein gespiegelter Beamer (`output HDMI-A-1 position 0,0` bei gleichzeitig
> `scale 1.5` auf dem Panel) zwingt Sway zu einer Software-Kopie des
> Framebuffers. Das kostet spürbar Leistung.
>
> Für Präsentationen besser: **nebeneinander**, und das zu zeigende Fenster auf
> den Beamer schieben. Oder für die Dauer der Präsentation `scale 1` auf dem
> Panel.

## Der Login-Screen

Der Noctalia Greeter läuft unter `greetd` **vor** der Sway-Session. Weder das
Sway-Drop-in noch `~/.config/kanshi/config` wirken dort. (Bis Dezember 2026 war
es SDDM; das Paket ist als Rückweg noch im Image.)

| Datei | Zweck |
|---|---|
| `/etc/greetd/config.toml` | startet `noctalia-greeter-session` als Benutzer `greetd` |
| `/etc/noctalia-greeter/greeter.toml` | Sitzung, Tastatur, Mauszeiger, Monitore |
| `/var/lib/noctalia-greeter/greeter.toml` | Link auf die Datei darüber, per tmpfiles |
| `/var/lib/noctalia-greeter/sync.toml` | schreibt `noctalia msg greeter-sync`; `greeter.toml` hat Vorrang |

Ohne Vorgabe ordnet der Greeter Monitore nach Anschlussnamen an. Anordnung und
Skalierung stehen je Rechner in atomic-logbook
(`hosts/<id>/files/etc/noctalia-greeter/greeter.toml`), und
`scripts/apply-host.sh --apply` kopiert sie nach `/etc/noctalia-greeter/`. Die
Datei ersetzt die Image-Vorgabe vollständig, sie wird nicht zusammengeführt.
Positionen sind logische Pixel, also nach der Skalierung:

```toml
[output]
layout = "VGA-1:0,0; HDMI-A-1:1280,0; DVI-I-1:2560,0"
scales = "VGA-1:1.5; HDMI-A-1:1.5; DVI-I-1:1.5"
```

Hintergrund und Farben kommen aus Noctalia. Nach jeder Änderung neu kopieren
(fragt nach dem Admin-Passwort, sichtbar beim nächsten Anmelden):

```bash
noctalia msg greeter-sync
```

In den Einstellungen von Noctalia 5.8.0 fehlte die Gruppe „Greeter" auf dem
Dozenten-PC, Ursache ungeklärt; der Befehl funktioniert unabhängig davon.

> [!warning] greetd liest `~/.bash_profile` nicht
> SDDM startete die Sitzung über eine Login-Shell, `greetd` liest nur
> `/etc/profile` und `~/.profile`. Den `PATH` setzt deshalb
> `/usr/lib/environment.d/10-path.conf`.

**Zurück zu SDDM** (notfalls im TTY, `Strg+Alt+F3`):

```bash
sudo systemctl disable greetd
sudo systemctl enable --force sddm
sudo systemctl reboot
```

### Tastatur im Login-Screen

Der Greeter nimmt `[keyboard]` aus der `greeter.toml` (`de`, `nodeadkeys`). Die
`KEYMAP` aus `/etc/vconsole.conf` gilt nur für das TTY. Das Image liefert dafür eine
Vorlage, die `systemd-tmpfiles` beim ersten Boot nach `/etc` kopiert **falls
dort noch keine liegt** (Typ `C` überschreibt nie):

```
KEYMAP=de-nodeadkeys
FONT=eurlatgr
```

Nachträglich ändern:

```nu
sudo localectl set-keymap de-nodeadkeys
sudo localectl set-x11-keymap de "" nodeadkeys
```

`set-x11-keymap` schreibt `/etc/X11/xorg.conf.d/00-keyboard.conf`. Sway liest
das nicht, der Noctalia Greeter nur ohne eigenes `[keyboard]`. Außerdem ist es die Quelle, aus der die
`locale1`-Brücke schöpfen würde, falls du sie später doch einsetzt.

> [!important] Drei Orte, eine Belegung
> | Ort | Quelle |
> |---|---|
> | TTY | `/etc/vconsole.conf` |
> | Greeter | `/etc/noctalia-greeter/greeter.toml` |
> | Sway-Session | `/usr/share/sway/config.d/50-keyboard.conf` |
>
> Alle drei müssen übereinstimmen. Sie tun es nicht von allein.
