# Noctarow

Custom bootc/OCI-Image auf Basis von Fedora Sway Atomic 45 mit Noctalia 5.
Ziel-Registry: `quay.io/metarow/noctarow` (angelegt, aber noch leer)
Zielhardware: x86_64-Flotte der MetaRow Software UG, aktuell drei Geräte,
siehe `docs/06-lenovo-yoga-deployment.md#für-die-flotte`

Betreiber: MetaRow Software UG

> [!info] Stand: im Betrieb, Verteilung noch lokal
> Noctalia 5 (Paket `noctalia`) kommt per `dnf` aus den Fedora-Updates.
> `nushell`/`helix` kommen **nicht** ins Image, sondern zur Laufzeit über
> Homebrew (`/var/home/linuxbrew`). Login-Shell bleibt `bash`, `nushell` ist
> nur dem Terminal (foot) zugeordnet. Details in
> `docs/15-noctarow-basis-image.md`.
>
> Fedora 45 mit Noctalia 5 läuft auf allen drei Geräten (Dozenten-PC seit
> 2026-12-21, Yoga 920 seit 2026-12-22, ASUS X515JA seit 2026-12-23).
>
> **Umstellung auf quay.io (Entscheidung 2026-12-23):** Das Basis-Image wird
> einmal gebaut und über `quay.io/metarow/noctarow` verteilt, die Notebooks
> folgen `:stable`. Bis zum ersten `noctarow release` ist die Registry leer
> und jedes Gerät läuft auf seinem lokalen Build. Der Dozenten-PC bleibt bei
> der lokal gebauten DisplayLink-Variante.
>
> **Anpassungen je Rechner** liegen nicht mehr hier, sondern im Projekt
> atomic-logbook unter `hosts/<id>/files/`.

## Struktur

| Pfad | Zweck |
|---|---|
| `Containerfile` | Basis-Image-Definition |
| `Containerfile.displaylink` | abgeleitetes Image `FROM noctarow:45` mit evdi + DisplayLinkManager — nur für den Dozenten-PC, siehe `docs/23-displaylink-evdi-dozenten-pc.md` |
| `overlay/` | spiegelt das Image 1:1, `COPY overlay/ /` im Build — Sway-Drop-ins, foot-Default, Anmeldebildschirm (greetd + Noctalia Greeter), vconsole, tmpfiles, Homebrew-Bootstrap (systemd-User-Unit + Skript), Terminal-Shell-Wrapper |
| `scripts/` | noctarow.nu (Build, Test, `release`/`promote` nach quay.io, `build-displaylink` für die abgeleitete Variante) |
| `docs/` | Projektnotizen, Index in `docs/README.md` |

## Grundsätze

- **Was alle brauchen, gehört ins Image; was nur diese Maschine braucht, nach
  `/etc`.** `rpm-ostree install` ist zum Bootstrappen erlaubt, aber temporär —
  Dauerlayer brechen den sauberen Update-Pfad.
- **System-weite Drop-ins** unter `/usr/share` bzw. `/etc`, keine
  `~/.config`-Dateien im Image.
- **Keine Top-Level-`~/.config/sway/config`** — Sway überspringt sonst die
  System-Default komplett (schwarzer Bildschirm).
- **Skalierung:** Der Image-Default ist bewusst konservativ `output * scale 1`,
  damit unbekannte Hardware startet. Abweichungen sind hostspezifisch und
  liegen in atomic-logbook (`hosts/<id>/files/`), etwa `scale 1.5` auf dem Yoga
  und `scale 1.3` auf dem ASUS. Hintergrund: `docs/05-hidpi-und-monitore.md`.

## Bauen und veröffentlichen (Nushell)

Das Basis-Image wird auf **einem** Rechner gebaut und nach quay.io
hochgeladen. Einmalig vorher: `podman login quay.io`, siehe
`docs/04-quay-veroeffentlichung.md`.

```nu
use scripts/noctarow.nu *

noctarow doctor                  # Umgebung prüfen
noctarow build --no-cache        # Basis-Image, rootless
noctarow release                 # -> :45 und :45.<datum>
noctarow promote 45.20261223     # nach dem Test: :stable auf diesen Stand
```

Nur lokal, für Tests und für den Dozenten-PC:

```nu
noctarow build-displaylink       # setzt den Basis-Build voraus
noctarow to-root                 # rootless -> root's containers-storage
```

`to-root` ist nötig, weil `bootc switch --transport containers-storage` als
root läuft und deshalb nur `/var/lib/containers/storage` sieht. Für die
abgeleitete Variante `noctarow to-root --image noctarow-displaylink`.

## Wechseln

Einmalig je Notebook, vorher das laufende Deployment pinnen:

```bash
sudo ostree admin pin 0
sudo bootc switch quay.io/metarow/noctarow:stable
sudo systemctl reboot
```

Danach genügt `sudo bootc upgrade`. Lokaler Build ohne Registry:

```bash
sudo bootc switch --transport containers-storage localhost/noctarow:45
```

> [!warning] Gleiche Referenz, neuer Inhalt: `switch` ist ein No-Op
> Läuft die Maschine schon auf genau dieser Referenz, meldet `switch`
> „Image specification is unchanged." und tut nichts. Dann `sudo bootc upgrade`
> verwenden. Am ASUS reproduziert, siehe
> `docs/06-lenovo-yoga-deployment.md#umschalten`.

## Zurückrollen

```bash
sudo bootc rollback
sudo systemctl reboot
```

## Offen

Der erste Punkt blockiert die Verteilung, alles andere ist Komfort.

- [ ] **Erstes Image nach quay.io.** `quay.io/metarow/noctarow` ist angelegt,
      aber ohne Tags. `noctarow release`, testen, `noctarow promote`.
      Ablauf: `docs/04-quay-veroeffentlichung.md`
- [ ] **`LICENSE` anlegen.** Das GitHub-Repo ist öffentlich, eine Lizenzdatei
      fehlt. Vorlage in `docs/10-github-repository.md#schritt-2`
- [ ] **CI entscheiden.** `docs/10` beschreibt einen Multi-Arch-Workflow,
      `docs/04` stellt Multi-Arch zurück, `.github/` existiert nicht.
      Widerspruch auflösen, dann eins von beidem umsetzen
- [ ] cosign-Signierung der Images
- [ ] QEMU-Vortest vor dem Bare-Metal-Boot
- [ ] VPN: dem 45er Image fehlen gegenüber `:44` die NetworkManager-Module für
      L2TP, Libreswan, SSTP und VPNC. Prüfen, ob ein Gerät sie braucht
