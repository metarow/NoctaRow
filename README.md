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
> Fedora 45 mit Noctalia 5 läuft auf dem **Dozenten-PC** (seit 2026-12-21, auf
> der abgeleiteten DisplayLink-Variante). **ASUS X515JA** und **Yoga 920**
> laufen noch auf dem 44er Image mit Noctalia 4. Letzter Repo-Stand dafür ist
> `936b1e9`; neu bauen lässt er sich zurzeit nicht, weil `noctalia-legacy` in
> Terra fehlt.
>
> **Jede Maschine baut bisher selbst** und schaltet über
> `--transport containers-storage` um. Die Registry ist noch leer, ein
> `bootc switch quay.io/metarow/noctarow:stable` funktioniert daher **nicht**.
> Solange das so ist, gibt es keinen gemeinsamen Flottenstand, nur drei
> lokale Builds. Siehe „Offen" unten.

## Struktur

| Pfad | Zweck |
|---|---|
| `Containerfile` | Basis-Image-Definition |
| `Containerfile.displaylink` | abgeleitetes Image `FROM noctarow:45` mit evdi + DisplayLinkManager — nur für den Dozenten-PC, siehe `docs/23-displaylink-evdi-dozenten-pc.md` |
| `overlay/` | spiegelt das Image 1:1, `COPY overlay/ /` im Build — Sway-Drop-ins, foot-Default, Anmeldebildschirm (greetd + Noctalia Greeter), vconsole, tmpfiles, Homebrew-Bootstrap (systemd-User-Unit + Skript), Terminal-Shell-Wrapper |
| `hosts/<name>/` | hostspezifische Overrides (Output, Tastatur, kanshi, Noctalia-Settings, Greeter), per `noctarow apply-host <name>` — aktuell `yoga920`, `asus-x515ja`, `dozenten-pc` |
| `scripts/` | noctarow.nu (Build/Test/Push, `build-displaylink` für die abgeleitete Variante) |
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
  liegen in `hosts/<name>/70-output.conf`, etwa `scale 1.5` auf dem 4K-Yoga
  und `scale 1.3` auf dem ASUS. Hintergrund: `docs/05-hidpi-und-monitore.md`.

## Bauen (auf der Zielmaschine selbst, Nushell)

Jede Maschine ist zugleich Build- und Zielmaschine, es gibt keinen
Cross-Build und keine zentrale Build-Maschine.

```nu
use scripts/noctarow.nu *

noctarow doctor                  # Umgebung prüfen
noctarow build                   # Basis-Image, rootless
noctarow build-displaylink       # nur Dozenten-PC, setzt den Basis-Build voraus
noctarow to-root                 # rootless -> root's containers-storage
```

`to-root` ist nötig, weil `bootc switch --transport containers-storage` als
root läuft und deshalb nur `/var/lib/containers/storage` sieht. Für die
abgeleitete Variante `noctarow to-root --image noctarow-displaylink`.

## Wechseln

```bash
sudo bootc switch --transport containers-storage localhost/noctarow:45
sudo systemctl reboot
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

Die ersten drei Punkte blockieren den Flottenbetrieb, alles andere ist
Komfort.

- [ ] **Images nach quay.io pushen.** `quay.io/metarow/noctarow` ist angelegt,
      aber ohne Tags. Bis dahin baut jede Maschine selbst und `:stable` aus
      `docs/06` existiert nicht. Ablauf: `docs/04-quay-veroeffentlichung.md`
- [ ] **`LICENSE` anlegen.** Das GitHub-Repo ist öffentlich, eine Lizenzdatei
      fehlt. Vorlage in `docs/10-github-repository.md#schritt-2`
- [ ] **CI entscheiden.** `docs/10` beschreibt einen Multi-Arch-Workflow,
      `docs/04` stellt Multi-Arch zurück, `.github/` existiert nicht.
      Widerspruch auflösen, dann eins von beidem umsetzen
- [ ] cosign-Signierung der Images
- [ ] QEMU-Vortest vor dem Bare-Metal-Boot
- [ ] Entscheidung: Yoga 920 und ASUS X515JA auf Fedora 45 mit Noctalia 5
      heben oder auf dem 44er Stand lassen. Vorher je eine `noctalia.toml` in
      `hosts/yoga920/` und `hosts/asus-x515ja/` anlegen
- [ ] VPN: dem 45er Image fehlen gegenüber `:44` die NetworkManager-Module für
      L2TP, Libreswan, SSTP und VPNC. Prüfen, ob ein Gerät sie braucht
