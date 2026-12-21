---
titel: Quellen und Upstream-Repos
teil_von: "[[README]]"
tags: [referenz, upstream]
---

# 07 — Quellen und Upstream

## Fedora Atomic Desktops

| Was | Wo |
|---|---|
| Image-Definition (Treefiles, `fedora-sericea.yaml`) | `pagure.io/workstation-ostree-config` |
| SIG, Issue-Tracker, Doku | `forge.fedoraproject.org/atomic-desktops` (Forgejo) |
| CI-Test-Builds (unsere Basis) | `gitlab.com/fedora/ostree/ci-test` |
| Registry | `quay.io/fedora-ostree-desktops/sway-atomic` |

> [!note] Kein offizielles GitHub-Repo
> Was auf GitHub liegt, sind Spiegel und Forks. Der `fedora-silverblue`-Org
> gehört nur ein Issue-Tracker für Silverblue.

## Sway auf Fedora

| Was | Wo |
|---|---|
| Fedora-Sway-Konfiguration (`sway-config-fedora`) | `gitlab.com/fedora/sigs/sway/sway-config-fedora` |
| `layered-include`, `sway-session.target` | Paket `sway-systemd`, upstream `github.com/alebastr/sway-systemd` |

Der Merge Request, der das Tastaturproblem upstream beheben soll, liegt gegen
`sway-config-fedora`. Bis er durch ist, ist unser Drop-in die Lösung.

## Noctalia

| Was | Wo |
|---|---|
| Noctalia 5, upstream | `github.com/noctalia-dev/noctalia` |
| Noctalia 5, Paket `noctalia` | Fedora-Updates, ab Fedora 45 |
| Noctalia 4 (nur Images bis Fedora 44) | `github.com/noctalia-dev/noctalia-shell`, Paket `noctalia-legacy` aus Terra (Fyra Labs) |

Noctalia 5 ist ein einzelnes Programm und braucht weder Quickshell noch ein
Fremdrepo. `terra.repo` ist deshalb seit 2026-12-21 nicht mehr im Repo.

> [!warning] Noctalia 4 ist zurzeit nicht neu baubar
> `noctalia-legacy` ist aus Terra verschwunden (Stand 2026-12-15). Die Images
> auf dem Yoga und dem ASUS bleiben deshalb auf ihrem Stand. Warum v4 den Fork
> `noctalia-qs` statt Fedoras `quickshell` brauchte, steht in
> [[docs/16-erkenntnisse-noctalia-container#`noctalia-qs` kollidiert mit Fedoras `quickshell`]].

> [!note] `matugen`, `cliphist` und `cava` sind nicht mehr im Image
> Sie kamen als Weak Dependencies von Noctalia 4 mit. Noctalia 5 zieht sie
> nicht nach (geprüft in `localhost/noctarow-displaylink:45`). Wer sie braucht,
> installiert sie selbst.

## DisplayLink / evdi (nur Dozenten-PC)

| Was | Wo |
|---|---|
| `displaylink` + `evdi` (COPR) | `copr.fedorainfracloud.org/coprs/crashdummy/Displaylink` |
| evdi upstream | `github.com/DisplayLink/evdi` |

Einzige COPR-Quelle im Projekt und bewusst nicht im Basis-Image, sondern im
abgeleiteten `Containerfile.displaylink`. Begründung:
[[docs/23-displaylink-evdi-dozenten-pc#Architekturentscheidung: evdi gehört NICHT ins Basis-Image]].

## bootc

| Was | Wo |
|---|---|
| bootc | `containers.github.io/bootc/` |
| bootc-image-builder | `quay.io/centos-bootc/bootc-image-builder` |

## Dell XPS 13 9345 (nur zur Einordnung)

Kein Deployment-Ziel. Für den Fall, dass sich das ändert:

- Firmware seit März 2026 upstream in `linux-firmware`
- `dell-xps-ec`-Treiber (Lüfter, Thermik, Suspend) von Aleksandrs Vinarskis
- Kernel-Repo: `linux-x1e80100-dell-tributo`
- DTB: `x1e80100-dell-xps13-9345.dtb`
- Linux bootet auf EL1 → **kein KVM**

Stock-Fedora-aarch64 endet auf diesem Gerät berichteterweise im Bootloop.
