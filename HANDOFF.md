# Übergabe

| | |
|---|---|
| Stand | 2026-12-23 21:14 |
| Von Rechner | fedora.fritz.box |
| Branch | main @ c20f0d8 (Stand vor dem Übergabe-Commit) |
| Uncommittet | nein |
| Chat-Protokoll | 2026-12-23 NoctaRow lokale Builds aufräumen.md |

## Ziel
Das NoctaRow-Basis-Image wird zentral gebaut und über
`quay.io/metarow/noctarow` verteilt, die Notebooks folgen `:stable`. In dieser
Session wurden auf diesem Rechner die überflüssigen lokalen Builds aufgeräumt.

## Erledigt in dieser Session
- Alle NoctaRow- und `sway-atomic`-Images im Benutzer-Podman gelöscht, dazu alle
  Images im Root-Podman. `/var`: 60 GB frei statt 32 GB.
- Angepinnten Boot-Eintrag mit Fedora 44 entfernt, `rpm-ostree cleanup -b` ausgeführt.
- `README.md` und `docs/README.md` auf quay.io als aktiven Verteilweg
  aktualisiert (`c20f0d8`, auf GitHub).
- Git-Remote `origin` (Webhoster) entfernt, `github` ist das einzige Remote.

## Nächster Schritt
Keine angefangene Arbeit. Vorschlag für den Einstieg: `LICENSE` anlegen, erster
Punkt der Offen-Liste in `README.md`, Vorlage in
`docs/10-github-repository.md#schritt-2`. Die Reihenfolge ist nicht mit dem
Nutzer abgestimmt.

Weitere offene Punkte:
- Nur auf diesem Rechner: Läuft `stable` einige Tage gut, den angepinnten 45er
  entfernen. Index mit `sudo ostree admin status` prüfen, dann
  `sudo ostree admin pin --unpin <n>`, `sudo ostree admin undeploy <n>`,
  `sudo rpm-ostree cleanup -b`.
- CI entscheiden: `docs/10` und `docs/04` widersprechen sich bei Multi-Arch.
- cosign-Signierung, QEMU-Vortest, fehlende VPN-Module (siehe `README.md`).

## Entscheidungen
- Lokal gebauten 45er vom 2026-12-22 behalten – einziges Rückfallsystem, solange
  `stable` neu ist (verworfene Alternative: sofort entfernen).
- `origin` entfernt – das Repository existiert auf dem Server nicht mehr, der
  letzte bekannte Stand ist in `main` enthalten (verworfene Alternative: neu anlegen).

## Sackgassen und Erkenntnisse
- `podman images` zeigt Gesamtgrößen. Builds und Basis teilen sich Schichten, das
  Löschen von zwei 6,6-GB-Builds brachte deshalb nur 3 GB.
- Root- und Benutzer-Podman haben getrennte Speicher, beide einzeln prüfen.
- Boot-Einträge blieben nach dem Löschen der Podman-Images erhalten.
- Warum das Repository auf dem Webhoster fehlt, ist ungeklärt.

## Relevante Dateien
- `README.md` – Stand, Bau- und Wechselanleitung, Offen-Liste
- `docs/04-quay-veroeffentlichung.md` – Ablauf `release` und `promote`
- `scripts/noctarow.nu` – Build-, Test- und Veröffentlichungsbefehle

## Nicht in Git
- Dieser Rechner bootet `quay.io/metarow/noctarow:stable` (45.20261223.0),
  daneben liegt der angepinnte lokale Build 45.20261222.0.
- Ein lokaler Build lädt hier das Basis-Image `sway-atomic:45` neu herunter.
- Andere Klone können `origin` noch eingetragen haben. Dort `git pull github main`
  verwenden oder das Remote ebenfalls entfernen.
