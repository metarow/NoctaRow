---
titel: Noctarow-Basis-Image — atomic-brew als Ausgangspunkt
aliases: [Basis-Image-Entwurf, atomic-brew-Merge]
teil_von: "[[README]]"
tags: [bootc, podman, homebrew, sway, noctalia, nushell, containerfile, bash]
zielgeraet: x86_64-Flotte (Yoga 920, ASUS X515JA, Dozenten-PC)
erstellt: 2026-08-02
verifiziert_am: 2026-12-21
status: im Betrieb — Dozenten-PC auf Fedora 45, ASUS X515JA und Yoga 920 auf 44
---

# 15 — Noctarow-Basis-Image: atomic-brew + Noctarow-Konfiguration

> [!important] Umstellung auf Fedora 45 und Noctalia 5 (2026-12-21)
> - Basis ist `sway-atomic:45`, wählbar über `ARG FEDORA_MAJOR`.
> - `noctalia` kommt aus den Fedora-Updates. Terra, `noctalia-legacy`,
>   `noctalia-qs` und die QML-Kopie unter `/usr/share/noctarow/` entfallen.
> - `95-noctalia.conf` startet `noctalia` statt `qs -p …`.
> - `oo7-daemon.service` wird global eingeschaltet. Er ersetzt in Fedora 45
>   `gnome-keyring`, ist dort aber ab Werk aus.
>
> Dateien, `Containerfile` und Befehle unten sind auf diesem Stand. Die
> datierten Kästen direkt darunter beschreiben das 44er Image mit Noctalia 4.

> [!success] Containerfile umgestellt und rootless verifiziert (2026-08-14)
> Repo-Root-`Containerfile` und `overlay/`-Baum entsprechen jetzt exakt dieser
> Note. Rootless auf dem Yoga gebaut (`podman build`, kein `sudo`) und
> gegengeprüft:
> - `rpm -q noctalia-shell` → installiert (heute: `noctalia-legacy`, Terra-Rename)
> - `rpm -q nushell helix` im Image → **beide nicht installiert** (korrekt,
>   kommen per Brew)
> - Overlay-Skripte ausführbar, `foot.ini` zeigt auf den Terminal-Wrapper,
>   `font=size:14` (echter Yoga-Wert) blieb erhalten
> - `/etc/sway/environment`: Fedora-Bestand (`_JAVA_AWT_WM_NONREPARENTING=1`)
>   erhalten, `environment.noctarow`-Inhalt korrekt angehängt
> - `vconsole.conf.noctarow` liegt jetzt an `/usr/lib/vconsole.conf.noctarow`
>   — **Platzierungsfehler behoben**: die alte `COPY sddm/ →
>   /usr/lib/sddm/sddm.conf.d/` hätte `vconsole.conf` fälschlich in
>   `sddm.conf.d/` gelegt statt an den von `tmpfiles/noctarow.conf`
>   erwarteten Pfad. Nie gegen einen echten Build verifiziert gewesen (siehe
>   [[docs/16-erkenntnisse-noctalia-container#Offene Punkte (nur nach dem Switch messbar)]]).
> - `systemctl --global is-enabled homebrew-bootstrap.service` → `enabled`
> - `bootc container lint`: 10 Checks bestanden, nur die 3 bekannten
>   kosmetischen Warnungen (`nonempty-run-tmp`, `var-log`, `var-tmpfiles`)
>
> Außerdem verifiziert: `brew install --dry-run nushell helix` auf diesem
> x86_64-Yoga liefert **Bottles**, kein Quellbau nötig — löst den ersten
> offenen Punkt unten auf.

> [!success] Echter `sudo podman build` erfolgreich (2026-08-14)
> `sudo podman build -t quay.io/metarow/noctarow:44-amd64 .` lief auf dem
> Yoga vollständig durch (alle 11 Schritte, `LABEL` gesetzt), Image liegt als
> `quay.io/metarow/noctarow:44-amd64` in root's `containers-storage` — genau
> die Voraussetzung für `bootc switch --transport containers-storage`.

> [!success] Ausgerollt und live verifiziert (Stand 2026-09-15)
> Der Switch ist auf zwei Geräten vollzogen:
> - **ASUS X515JA**, 2026-08-25, per `bootc upgrade` (nicht `switch`, siehe
>   die No-Op-Falle in [[docs/06-lenovo-yoga-deployment#Umschalten]]).
>   Bar/Dock/Launcher sichtbar, Journal sauber.
>   Details: [[docs/24-noctarow-noctalia-handover]].
> - **Dozenten-PC**, 2026-09-15, auf der abgeleiteten DisplayLink-Variante
>   `localhost/noctarow-displaylink:44`. Details:
>   [[docs/23-displaylink-evdi-dozenten-pc]].
>
> Der **Yoga 920** läuft ebenfalls auf dem eigenen Image
> (`quay.io/metarow/noctarow:44-amd64` aus `containers-storage`, erfasst am
> 2026-12-10).
>
> Verteilung läuft weiterhin ausschließlich über `containers-storage`, jede
> Maschine baut selbst. `quay.io/metarow/noctarow` ist leer.

> [!important] Live-Stand auf dem Yoga zum Zeitpunkt des Umbaus
> Login-Shell war bereits `bash`. Homebrew war bereits bootstrapped
> (`/home/linuxbrew/.linuxbrew/bin/brew` vorhanden, Eigentümer `fritz`), aber
> `brew list` war leer. Das System lief auf dem reinen Upstream-Basisimage
> mit `rpm-ostree`-Layern `noctalia-shell` + `terra-release` — noch kein
> eigenes bootc-Image aktiv, noch kein `bootc switch` durchgeführt.

> [!important] Neues Vorgehen — überschreibt alte Annahmen
> 1. **nushell und helix kommen ausschließlich über Homebrew** nach
>    `/var/home/linuxbrew` — sie sind **nicht** Teil des Basis-Images.
> 2. **nushell wird nie Login-Shell.** Die Zuordnung geschieht in der
>    Terminal-Konfiguration (foot).
> 3. **Die Buildumgebung nutzt ausschließlich bash-Befehle.** Alle
>    Code-Blöcke in dieser Note sind bash; Nushell existiert auf dem
>    frisch geswitchten System erst nach dem Brew-Bootstrap.
>
> Damit gilt wieder der originale atomic-brew-Schnitt: Image = Basis +
> Toolchain + Noctalia-Konfiguration; Userland-Werkzeuge = brew in `/var`.

Zusammengeführt werden:

1. **atomic-brew** ([[docs/13-leitfaden-atomic-brew-homebrew]], Fehlerlog in
   [[docs/14-troubleshooting-atomic-brew]]): Build-Toolchain read-only in
   `/usr`, Homebrew zur Laufzeit in `/var/home/linuxbrew`, tmpfiles-Regel
   gegen die sudo-Falle des Installers, systemd-User-Unit als
   Erstinstallation, `COPY overlay/ /` als Strukturprinzip.
2. **Noctarow-Konfiguration** ([[docs/09-yoga-buildumgebung]] + Noctalia-
   Integration): `noctalia` per dnf aus Fedora, Sway-Drop-in-Kette,
   foot-Default, SDDM-HiDPI, Guard auf die v5-Linie.

> [!note] Bewusst akzeptierter Trade-off
> brew liefert „latest zum Installationszeitpunkt" — auf mehreren Geräten
> potenziell unterschiedliche nushell/helix-Versionen. Das ist mit dem
> neuen Vorgehen akzeptiert; dafür bleiben beide Tools unabhängig vom
> Image-Lebenszyklus aktuell und `bootc rollback` fasst sie nie an.

> [!note] Basis bleibt `sway-atomic`, nicht Hyprland
> Ein offizielles Hyprland-Atomic-Image aus `fedora-ostree-desktops`
> existiert nicht. Hyprland bleibt ein eigenes Modul/eigene Rolle in der
> Rollen-Matrix — nicht Teil dieses Basis-Images.

## Repo-Struktur

Strukturänderung gegenüber [[docs/09-yoga-buildumgebung]]: Die einzelnen
`COPY`-Zeilen weichen dem **Overlay-Prinzip** aus atomic-brew — ein
`COPY overlay/ /`, das Git-Layout spiegelt das Image 1:1.

```bash
mkdir -p overlay/usr/share/sway/config.d \
         overlay/usr/share/noctarow \
         overlay/usr/lib/tmpfiles.d \
         overlay/usr/lib/systemd/user \
         overlay/usr/libexec/noctarow \
         overlay/usr/lib/sddm/sddm.conf.d \
         overlay/etc/xdg/foot
```

| Pfad | Zweck |
|---|---|
| `Containerfile` | Image-Definition (unten) |
| `overlay/usr/share/sway/config.d/` | 20-no-swaybg, 30-borders, 50-keyboard, 70-output, kommentierte Platzhalter 90-bar/90-swayidle, 95-noctalia |
| `overlay/usr/share/noctarow/environment.noctarow` | wird im Build an `/etc/sway/environment` **angehängt** |
| `overlay/usr/lib/tmpfiles.d/homebrew.conf` | `/var/home/linuxbrew` vorab, User-owned |
| `overlay/usr/lib/systemd/user/homebrew-bootstrap.service` | Erstinstallation |
| `overlay/usr/libexec/noctarow/homebrew-bootstrap.sh` | Installer + nushell/helix/Leaf-Tools |
| `overlay/usr/libexec/noctarow/terminal-shell` | Terminal-Shell-Wrapper (nu, sonst bash) |
| `overlay/etc/xdg/foot/foot.ini` | System-Default, Shell-Zuordnung über den Wrapper |
| `overlay/usr/lib/sddm/sddm.conf.d/` | HiDPI + Tastatur |
| `scripts/` | `noctarow.nu`; Host-Dateien seit 2026-12-23 in atomic-logbook |

## Die Dateien

### `overlay/usr/lib/tmpfiles.d/homebrew.conf`

Der entscheidende Fix aus atomic-brew: existiert `/var/home/linuxbrew`
bereits User-owned, überspringt der Homebrew-Installer die sudo-Phase.
`/var`-Verzeichnisse werden auf Atomic deklarativ angelegt, nicht im
Containerfile.

```bash
cat > overlay/usr/lib/tmpfiles.d/homebrew.conf << 'EOF'
#Typ Pfad                 Modus User Gruppe Alter
d    /var/home/linuxbrew    0755  1000 1000   -
EOF
```

> [!tip] UID/GID 1000 statt `fritz`
> Der erste angelegte Nutzer ist auf jedem Gerät 1000 — das Overlay bleibt
> geräteübergreifend identisch. `systemd-tmpfiles-setup` läuft früh beim
> Boot, der User-Dienst erst nach Login: das Verzeichnis ist immer schon da.

### `overlay/usr/lib/systemd/user/homebrew-bootstrap.service`

```bash
cat > overlay/usr/lib/systemd/user/homebrew-bootstrap.service << 'EOF'
[Unit]
Description=Homebrew Erstinstallation nach /var/home/linuxbrew
ConditionPathExists=!/var/home/linuxbrew/.linuxbrew/bin/brew

[Service]
Type=oneshot
ExecStart=/usr/libexec/noctarow/homebrew-bootstrap.sh

[Install]
WantedBy=default.target
EOF
```

> [!warning] Kein `network-online.target` in der User-Session
> User-Units können nicht sauber auf das System-Netzwerkziel warten.
> Fehlt beim ersten Login das Netz, scheitert die Unit — und läuft beim
> nächsten Login erneut, weil `ConditionPathExists=!` auf das brew-Binary
> prüft. Bewusst so belassen: selbstheilend.

### `overlay/usr/libexec/noctarow/homebrew-bootstrap.sh`

Läuft als **User** (brew verlangt das). Installiert brew, verankert die
PATHs für **beide** Shells und zieht nushell/helix plus Leaf-Tools:

> [!note] Abdruck gekürzt
> Das Skript im Repo ist inzwischen länger: es verankert zusätzlich Helix als
> `EDITOR`/`VISUAL` in `env.nu`, `.bashrc`, `git config --global core.editor`
> und `~/.config/environment.d/10-noctarow-editor.conf`. Maßgeblich ist
> `overlay/usr/libexec/noctarow/homebrew-bootstrap.sh`, nicht dieser Abdruck.

```bash
cat > overlay/usr/libexec/noctarow/homebrew-bootstrap.sh << 'EOF'
#!/usr/bin/bash
set -euo pipefail

BREW=/var/home/linuxbrew/.linuxbrew/bin/brew
[ -x "$BREW" ] && exit 0

export NONINTERACTIVE=1
curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | bash

# bash-Seite verankern (idempotent)
if ! grep -q 'linuxbrew.*shellenv' "$HOME/.bashrc" 2>/dev/null; then
    echo 'eval "$(/var/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> "$HOME/.bashrc"
fi

# Userland: nushell und helix kommen AUSSCHLIESSLICH hierueber, nie per dnf
"$BREW" install nushell helix jq ripgrep

# nushell-Seite verankern: env.nu, marker-guarded (nushell liest kein profile.d)
NU_ENV="$HOME/.config/nushell/env.nu"
mkdir -p "$(dirname "$NU_ENV")"
if ! grep -q 'NOCTAROW-BREW' "$NU_ENV" 2>/dev/null; then
    cat >> "$NU_ENV" << 'NUEOF'
# >>> NOCTAROW-BREW >>>
$env.PATH = ($env.PATH | prepend [
    "/var/home/linuxbrew/.linuxbrew/bin"
    "/var/home/linuxbrew/.linuxbrew/sbin"
])
$env.HOMEBREW_PREFIX = "/var/home/linuxbrew/.linuxbrew"
$env.HOMEBREW_CELLAR = "/var/home/linuxbrew/.linuxbrew/Cellar"
$env.HOMEBREW_REPOSITORY = "/var/home/linuxbrew/.linuxbrew/Homebrew"
# <<< NOCTAROW-BREW <<<
NUEOF
fi
EOF
```

> [!note] User-Config statt Image-Drop-in — hier die richtige Ausnahme
> Das Prinzip „system-weite Drop-ins vor User-Configs" gilt für Dinge im
> Image. Die brew-nushell liegt aber selbst in `/var` und ihr Vendor-
> Autoload-Pfad ist beim brew-Build einkompiliert und nicht `/usr/share` —
> ein Image-Drop-in griffe ins Leere. Der Bootstrap schreibt deshalb
> marker-guarded in die User-`env.nu`, im selben Lebenszyklus wie brew.

### `overlay/usr/libexec/noctarow/terminal-shell` — der Wrapper

nushell wird dem Terminal zugeordnet, nicht dem Login. Damit foot auch im
Fenster zwischen erstem Login und abgeschlossenem Bootstrap (oder ohne
Netz) startfähig bleibt, zeigt `foot.ini` auf einen Wrapper:

```bash
cat > overlay/usr/libexec/noctarow/terminal-shell << 'EOF'
#!/usr/bin/bash
# Terminal-Shell-Zuordnung: nushell aus brew, Fallback bash.
NU=/var/home/linuxbrew/.linuxbrew/bin/nu
if [ -x "$NU" ]; then
    exec "$NU" "$@"
fi
exec /usr/bin/bash "$@"
EOF
```

### `overlay/etc/xdg/foot/foot.ini`

```bash
cat > overlay/etc/xdg/foot/foot.ini << 'EOF'
[main]
shell=/usr/libexec/noctarow/terminal-shell
font=monospace:size=14
EOF
```

Login-Shell bleibt unangetastet bash — kein `chsh`, kein
`/etc/passwd`-Risiko bei Image-Wechseln.

### Sway-Drop-ins und Environment

Unverändert aus dem Bestand übernehmen (`30-borders.conf`,
`50-keyboard.conf`, `70-output.conf` mit dem konservativen Image-Default
`output * scale 1`, kommentierte Platzhalter `90-bar.conf`/`90-swayidle.conf`,
`95-noctalia.conf` mit `exec noctalia`) —
jetzt unter `overlay/usr/share/sway/config.d/`.

> [!warning] Die 90-*-Dateien sind nicht leer, sondern kommentiert
> Entscheidend ist der **Dateiname**, nicht der Inhalt: gleicher Basename in
> `/usr/share/sway/config.d/` verdrängt die Datei des Basis-Images. Die
> Kommentare erklären, warum der Slot belegt ist. Ein `: > datei` würde sie
> löschen, ohne dass etwas auffällt.

```bash
printf 'exec noctalia\n' \
    > overlay/usr/share/sway/config.d/95-noctalia.conf
```

> [!check] Dokumentations-Drift hiermit aufgelöst: `/etc/sway/environment`
> Die Noctalia-Sitzung hat verifiziert: `/usr/share/sway/environment`
> **existiert auf Fedora nicht**; `/usr/bin/start-sway` sourct
> `/etc/sway/environment`. Das `COPY … /usr/share/sway/environment` aus
> [[docs/09-yoga-buildumgebung]] ist obsolet. Neuer Weg: die Datei liegt
> als `environment.noctarow` unter `/usr/share/noctarow/` und wird im
> Build **angehängt** — der Fedora-Bestand bleibt erhalten.
> `09-yoga-buildumgebung` entsprechend korrigieren.

## `Containerfile`

```dockerfile
ARG FEDORA_MAJOR=45
FROM quay.io/fedora-ostree-desktops/sway-atomic:${FEDORA_MAJOR}

# Manche Pakete verlangen ein vorhandenes /var/roothome, sonst bricht der Build ab.
RUN mkdir -p /var/roothome

# --- Schicht 1: Noctalia 5 (dnf) ---
# Seit Fedora 45 liegt Noctalia 5 in den regulaeren Fedora-Updates; Terra
# (frueher Quelle fuer noctalia-legacy, v4) wird nicht mehr gebraucht.
# v5 ist ein einzelnes Programm ohne Quickshell und ohne QML-Baum in /etc.
# Bewusst NICHT im Image: nushell und helix -- die kommen per brew nach /var.
RUN dnf install -y noctalia \
    && dnf clean all \
    && rm -rf /var/cache/libdnf5 /var/cache/dnf

# Guard: erfolgreicher dnf-Exit-Code ist KEIN Beweis der Installation,
# und es muss die v5-Linie sein (andere CLI und Konfiguration als v4).
RUN rpm -q noctalia \
    && test "$(rpm -q --qf '%{VERSION}' noctalia | cut -d. -f1)" = 5

# --- Schicht 2: Build-Toolchain für Homebrew (read-only in /usr) ---
# brew selbst landet zur Laufzeit in /var/home/linuxbrew, nie im Image.
RUN dnf -y install \
        @development-tools \
        gcc gcc-c++ make \
        procps-ng curl file git \
        libxcrypt-compat \
    && dnf clean all \
    && rm -rf /var/cache/libdnf5 /var/cache/dnf

# --- Schicht 3: Overlay (Sway, foot, SDDM, tmpfiles, Bootstrap, Wrapper) ---
COPY overlay/ /

# Guard: Sway muss Noctalia 5 starten, nicht mehr den v4-Aufruf ueber qs.
RUN test -x /usr/bin/noctalia \
    && grep -qx 'exec noctalia' /usr/share/sway/config.d/95-noctalia.conf

RUN chmod +x /usr/libexec/noctarow/homebrew-bootstrap.sh \
             /usr/libexec/noctarow/terminal-shell \
    && systemctl --global enable homebrew-bootstrap.service

# Schluesselbund: Fedora 45 ersetzt gnome-keyring durch oo7-daemon, schaltet
# den Dienst aber nicht ein -- ohne ihn fehlt org.freedesktop.secrets.
RUN systemctl --global enable oo7-daemon.service

# Sway-Umgebung: append, nicht ersetzen -- start-sway sourct /etc/sway/environment.
RUN cat /usr/share/noctarow/environment.noctarow >> /etc/sway/environment

# Qualitätssicherung
RUN bootc container lint

LABEL org.opencontainers.image.title="Noctarow" \
      org.opencontainers.image.description="Fedora Sway Atomic + Noctalia + Homebrew-Toolchain (nushell/helix via brew)" \
      org.opencontainers.image.vendor="MetaRow Software UG" \
      containers.bootc="1"
```

> [!note] Layer-Reihenfolge ist Cache-Strategie
> Noctalia ändert sich am häufigsten; die Toolchain-Schicht ist die
> stabilste und teuerste. Bei Config-Iterationen (nur Overlay) bleibt der
> gesamte dnf-Cache stehen.

## Bauen und aktivieren (Yoga, bash)

```bash
cd ~/projekte/noctarow

# sudo zwingend: Image muss in root's containers-storage für bootc switch
sudo podman build -t quay.io/metarow/noctarow:45-amd64 -t localhost/noctarow:45 .

# Guard von außen wiederholen — kostet Sekunden, spart einen Boot-Zyklus
sudo podman run --rm localhost/noctarow:45 rpm -q noctalia
sudo podman run --rm localhost/noctarow:45 bash -c \
    'test -x /usr/libexec/noctarow/homebrew-bootstrap.sh && test -x /usr/libexec/noctarow/terminal-shell && echo overlay-ok'
```

Aktivieren und Rückweg:

```bash
sudo bootc switch --transport containers-storage localhost/noctarow:45
sudo systemctl reboot

# Rückweg
sudo bootc rollback
sudo systemctl reboot
```

> [!info] `/var` überlebt Rollback und Image-Wechsel
> `/var/home/linuxbrew` bleibt bei jedem Wechsel erhalten — Rückschalten
> entfernt brew, nushell und helix **nicht**. Sauberes Entfernen bei
> Bedarf:
> ```bash
> sudo rm -rf /var/home/linuxbrew
> ```

## Erstlogin-Kontrolle (nach Switch, bash)

```bash
# tmpfiles hat vorbereitet?
ls -ld /var/home/linuxbrew

# Bootstrap gelaufen?
systemctl --user status homebrew-bootstrap.service
test -x /var/home/linuxbrew/.linuxbrew/bin/brew && echo brew-ok

# Werkzeuge da, und zwar aus brew?
/var/home/linuxbrew/.linuxbrew/bin/nu --version
/var/home/linuxbrew/.linuxbrew/bin/hx --version
command -v nu hx        # nach neuem bash-Login: brew-Pfade

# Terminal-Zuordnung: neues foot-Fenster öffnen -> landet in nushell.
# Kontrolle dort: `version` und `$env.PATH | where $it =~ linuxbrew`

# Login-Shell unangetastet?
getent passwd "$USER" | cut -d: -f7    # -> /bin/bash
```

## Offene Punkte

- [x] `brew install --dry-run nushell helix` auf x86_64: **Bottles
      vorhanden**, kein Quelltext-Bau nötig (verifiziert 2026-08-14, direkt
      auf dem Yoga)
- [x] Containerfile + Overlay-Struktur umgesetzt und rootless gebaut/verifiziert
      (2026-08-14)
- [x] Echter `sudo podman build` (root-Storage) — erfolgreich (2026-08-14)
- [x] `bootc switch` + Reboot — vollzogen auf ASUS X515JA (2026-08-25) und
      Dozenten-PC (2026-09-15), siehe Callout oben. Yoga 920 läuft ebenfalls
      auf dem 44er Image.
- [x] `90-bar.conf` gegen `sway-config-fedora` verifiziert (2026-09-15): das
      Basis-Image liefert einen `bar { swaybar_command waybar }`-Block, also
      beides zugleich. Unser gleichnamiger Platzhalter verdrängt ihn.
      Details: [[docs/16-erkenntnisse-noctalia-container#Die Statuszeile: bar-Block mit waybar als Kommando]]
- [ ] Erstlogin-Kontrolle: der Homebrew-Bootstrap-Lauf selbst auf einem
      frisch geswitchten Gerät, nicht nur der Image-Inhalt
- [ ] Erstlogin-Fenster live testen: foot **vor** abgeschlossenem
      Bootstrap öffnen → Wrapper muss sauber in bash landen
- [ ] Toolchain-Größe messen (`@development-tools` ist schwer) — Kandidat
      fürs Abspecken, falls die 15-GB-`/var`-Grenze auf dem Yoga drückt
- [ ] Rollen-Matrix bestätigen: `10-core` (Toolchain + Bootstrap inkl.
      nushell/helix) in allen Rollen — deckt sich wieder mit dem
      atomic-brew-Original
- [ ] Hyprland-Rolle: separates Modul evaluieren (COPR-Quelle, kein
      offizielles Atomic-Image) — nicht Teil der Basis
