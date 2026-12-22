# Lenovo Yoga 920-13IKB

13,9" Panel, **Full HD (1920x1080)**, laeuft mit `scale 1.5` (1280x720 logisch);
`scale 1.25` war zu klein. Bis Dezember 2026 stand hier faelschlich 4K. Details:
[[docs/05-hidpi-und-monitore]].

Ausgabename ermitteln:

    swaymsg -t get_outputs | jq -r '.[] | "\(.name)  \(.make) \(.model)  \(.current_mode.width)x\(.current_mode.height)"'

`noctarow apply-host yoga920` deployt die Dateien hier:

- `*.conf` → `/etc/sway/config.d/`, verdraengt die gleichnamigen Defaults
  aus `/usr/share/sway/config.d/`.
- `kanshi-config` → `~/.config/kanshi/config`.
- `greeter.toml` → `/etc/noctalia-greeter/`: Skalierung 1.5, Bildschirm nach 5 Minuten aus.
  Siehe [[docs/05-hidpi-und-monitore#Der Login-Screen]].
- `noctalia.toml` → `~/.config/noctalia/config.toml` (Noctalia 5, ab Fedora 45),
  von Hand aus den v4-Einstellungen uebertragen. Ruhezustand nur im Akkubetrieb.
- `noctalia-settings.json` → `~/.config/noctalia/settings.json` (nur v4). Enthaelt
  auch persoenlichen Zustand (Wallpaper-Pfad, Farbschema, Pinned Apps) —
  nach jeder Aenderung in der Noctalia-UI hier manuell nachziehen, sonst
  ueberschreibt der naechste `apply-host` sie wieder.
