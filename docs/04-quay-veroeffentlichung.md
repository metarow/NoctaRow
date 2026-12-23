---
titel: Veröffentlichung auf quay.io
teil_von: "[[README]]"
tags: [quay, registry, oci, robot, tags, cosign]
---

# 04 — Veröffentlichung auf quay.io

Von der Anmeldung bis zum freigegebenen Image: `quay.io/metarow/noctarow`,
öffentlich, vorerst nur `amd64`. Die Notebooks beziehen es von dort.
Alle Befehle für Nushell, im Verzeichnis `~/Projekte/NoctaRow`.

`noctarow …` ist kein Programm, sondern ein Nushell-Modul. In jedem neuen
Terminal einmal laden, sonst meldet Nushell „Command `noctarow` not found":

```nu
use ~/Projekte/NoctaRow/scripts/noctarow.nu *
```

> [!warning] Noch nicht vollständig durchlaufen (Stand 2026-12-23)
> Schritte 1 bis 7 sind durchlaufen, die Umstellung der Notebooks noch
> nicht. Menünamen der Weboberfläche sind
> nicht am aktuellen Stand geprüft. Beim ersten Durchlauf berichtigen.

## Überblick

| Schritt | Wie oft | Wo |
|---|---|---|
| 1. Konto und Repository prüfen | einmal | Browser |
| 2. Robot-Account anlegen | einmal | Browser |
| 3. Anmelden | nach jedem Neustart, oder dauerhaft | Terminal |
| 4. Bauen und im Container testen | je Version | Terminal |
| 5. Hochladen | je Version | Terminal |
| 6. Upload prüfen | je Version | Terminal |
| 7. Freigeben | je Version | Terminal |
| 8. Notebooks umstellen oder aktualisieren | je Version | Notebook |

> [!danger] Zugangsdaten
> Passwörter, Tokens und `auth.json` gehören nicht in dieses Repository, nicht
> in ein Skript und nicht in einen Chat mit einem KI-Agenten. Die Schritte 1
> bis 3 führst du selbst aus.

## Schritt 1 — Konto und Repository prüfen

1. Auf <https://quay.io> mit dem Red-Hat-Account von MetaRow anmelden.
2. `https://quay.io/repository/metarow/noctarow` öffnen.
3. Prüfen: Sind die Einstellungen (*Settings*) sichtbar? Nur dann hat das
   Konto Verwaltungsrechte.
4. Prüfen: Die Sichtbarkeit steht auf *Public*. Sonst brauchen die Notebooks
   eine Anmeldung.

Fehlen die Einstellungen, gehört `metarow` zu einem anderen Konto. Dann hier
anhalten und das zuerst klären.

> [!info] `metarow` ist ein persönliches Konto, keine Organisation
> So meldet es die API (`is_organization: false`, 2026-12-23). Für die
> Veröffentlichung genügt das. Eine Organisation wird erst wichtig, wenn
> mehrere Personen verwalten sollen. Ein späterer Umzug unter einen anderen
> Namen hieße, jedes Notebook auf die neue Adresse umzustellen.

```nu
http get https://quay.io/api/v1/repository/metarow/noctarow | select is_public is_organization
```

Öffentliche Repositories sind laut Red Hat kostenlos
(<https://access.redhat.com/articles/quayio-help>, Stand Dezember 2024).

## Schritt 2 — Robot-Account anlegen

Ein Robot-Account hat ein eigenes Token und nur die Rechte, die er braucht.
Geht das Token verloren, wird nur dieses ersetzt, nicht das Hauptpasswort.

1. In den Kontoeinstellungen den Bereich *Robot Accounts* öffnen und
   *Create Robot Account* wählen. (Bei einer Organisation liegt der Bereich in
   der Ansicht der Organisation.)
2. Name `noctarow_push`. Der vollständige Name ist dann
   `metarow+noctarow_push`.
3. Dem Robot auf dem Repository `noctarow` das Recht **Write** geben, nicht
   *Admin*. Nachträglich geht das im Repository unter *Settings* bei den
   Berechtigungen.
4. Den Robot anklicken. Dort steht das Token. In den Passwortmanager legen.

## Schritt 3 — Anmelden

Im eigenen Terminal, nicht über einen Agenten:

```nu
podman login quay.io
```

- Benutzername: `metarow+noctarow_push`
- Passwort: das Token des Robots

Prüfen (zeigt nur den Namen):

```nu
podman login --get-login quay.io
```

Die Anmeldung liegt unter `$XDG_RUNTIME_DIR/containers/auth.json` und ist nach
einem Neustart weg. `skopeo` nutzt dieselbe Datei, deshalb gilt sie auch für
`promote`.

> [!tip] Dauerhaft anmelden
> ```nu
> podman login --authfile ("~/.config/containers/auth.json" | path expand) quay.io
> ```
> Diese Datei lesen Podman und Skopeo von selbst, wenn die erste fehlt; eine
> Umgebungsvariable ist nicht nötig. Das Token liegt darin nur kodiert, nicht
> verschlüsselt. Auf dem Rechner, der nicht hochlädt, gar nicht anmelden.

## Schritt 4 — Bauen und testen

```nu
use scripts/noctarow.nu *
noctarow doctor
podman pull quay.io/fedora-ostree-desktops/sway-atomic:45
noctarow build --no-cache
```

Ohne das `podman pull` verwendet der Build ein altes, schon vorhandenes
Basis-Image. Den Commit notieren, er gehört ins Logbuch:

```nu
git status --short
git log -1 --oneline
```

Der Arbeitsbaum soll sauber und gepusht sein, sonst lässt sich das Image nicht
nachvollziehen.

**Prüfliste vor dem Hochladen:**

- [ ] Build ohne Fehler, `bootc container lint` am Ende bestanden
- [ ] `noctarow test-nested`: Sway startet, Leiste und Dock erscheinen
- [ ] deutsches Tastaturlayout (`noctarow keyboard-check`)
- [ ] keine Zugangsdaten in `overlay/`, das Image ist öffentlich

Einzelheiten und erwartete Meldungen: [[docs/03-bauen-und-testen]].

## Schritt 5 — Hochladen

```nu
noctarow release
```

Lädt `localhost/noctarow:45` als `:45.<datum>` und `:45` hoch. `:stable`
bleibt unverändert, die Notebooks merken davon nichts. Der erste Upload
umfasst mehrere Gigabyte, spätere nur geänderte Schichten.

Den festen Stand gibt es schon? Dann bricht der Befehl ab. Zweiter Build am
selben Tag:

```nu
noctarow release --stand 20261223.1
```

## Schritt 6 — Upload prüfen

Ohne Anmeldung, also so, wie ein Notebook das Image sieht:

```nu
skopeo list-tags --no-creds docker://quay.io/metarow/noctarow
skopeo inspect --no-creds docker://quay.io/metarow/noctarow:45.20261223 | from json | select Digest Created Architecture
```

- [ ] Beide Tags sind da
- [ ] `Architecture` ist `amd64`, `Created` passt zum Build
- [ ] Kein Fehler `unauthorized`. Sonst ist das Repository nicht öffentlich
- [ ] Kein Ablaufdatum, die Spalte `expiration` fehlt oder ist leer:

```nu
http get "https://quay.io/api/v1/repository/metarow/noctarow/tag/?onlyActiveTags=true" | get tags | select name expiration?
```

Die Tag-Liste kann kurz nach dem Upload noch leer sein. `skopeo inspect` auf
den Tag selbst antwortet sofort.

> [!warning] Geerbtes Ablaufdatum
> Das Fedora-Basis-Image trägt `quay.expires-after=4w`. Ein abgeleitetes Image
> erbt das, und quay.io löscht dann auch dessen Tags nach vier Wochen
> (aufgefallen beim ersten Upload, 2026-12-23). `noctarow build` entfernt die
> Kennzeichnung, `noctarow release` lehnt ein Image mit ihr ab.

## Schritt 7 — Freigeben

Erst jetzt bekommt ein Notebook den neuen Stand:

```nu
noctarow promote 45.20261223
```

Prüfen, dass `stable` auf denselben Stand zeigt. Beide Digests müssen gleich
sein (die Anführungszeichen sind nötig, sonst liest Nushell den Tag als Zahl):

```nu
["45.20261223" "stable"] | each {|t| skopeo inspect --no-creds $"docker://quay.io/metarow/noctarow:($t)" | from json | get Digest }
```

**Rückweg:** denselben Befehl mit einem älteren festen Stand. Beim allerersten
Image gibt es noch keinen; dann hilft nur das vorige Deployment auf dem Rechner.

## Schritt 8 — Notebooks

Die Umstellung mit Pinnen, Rückweg und Anpassungen je Rechner steht im Projekt
atomic-logbook: `docs/runbooks/noctarow-image.md`. Zuerst ein Notebook
umstellen und prüfen, dann das zweite.

Ist ein Notebook umgestellt, reicht später:

```nu
sudo bootc upgrade
systemctl reboot
```

## Tag-Strategie

| Tag | Bedeutung | Wer nutzt es |
|---|---|---|
| `45` | neuester Build, folgt Fedora 45 | Entwicklung, Test |
| `45.20261223` | fester Stand, `release` überschreibt ihn nie | Rückweg, Vergleich |
| `stable` | Alias auf den geprüften festen Stand | **Notebooks, Schulungsflotte** |
| `45-amd64`, `45-arm64` | arch-spezifisch, erst mit Multi-Arch nötig | nur intern |

> [!important] Für die Flotte nie `:45`
> Ein Rechner, der mitten im Kurs auf ein frisch gebautes Image aktualisiert,
> ist ein Rechner, der mitten im Kurs kaputtgeht. Die Flotte zeigt auf
> `stable`, und du verschiebst `stable` bewusst, nach dem Test.

Alte feste Stände löschst du in der Weboberfläche. Den Stand, auf den `stable`
zeigt, und den davor behalten.

## Wenn etwas schiefgeht

| Meldung oder Lage | Ursache und Abhilfe |
|---|---|
| `unauthorized` beim Hochladen | nicht angemeldet (nach Neustart!) oder dem Robot fehlt *Write*: Schritt 2 und 3 |
| `unauthorized` beim Abruf ohne Anmeldung | Repository nicht öffentlich: Schritt 1 |
| Tag verschwindet nach vier Wochen | geerbtes Ablaufdatum, siehe Schritt 6 |
| `gibt es schon` | fester Stand vorhanden: `--stand <datum>.1` |
| Upload bricht ab | Befehl wiederholen, fertige Schichten werden übersprungen. Ist `:45.<datum>` schon oben, aber `:45` nicht, mit neuem `--stand` |
| Notebook bekommt kein Update | `promote` vergessen: Digests wie in Schritt 7 vergleichen |
| Token verloren oder sichtbar geworden | in der Robot-Ansicht neu erzeugen, das alte wird ungültig; danach `podman logout quay.io` und Schritt 3 |

## Multi-Arch: aktuell zurückgestellt

Alle Rechner sind x86_64, und es gibt keine aarch64-Build-Maschine im Projekt.
Eine Manifest-List mit `arm64` ist vertagt, bis eine solche Plattform ansteht.

Braucht es später doch `arm64`, ist der native GitHub-Actions-Runner der
richtige Weg (kein manueller Zweitrechner nötig) — siehe
[„Alternative: nativ bauen ohne zweite Maschine"](#alternative-nativ-bauen-ohne-zweite-maschine)
und [[docs/10-github-repository#Schritt 5 — Was `ubuntu-24.04-arm` bedeutet]].
Erst dann wird eine Manifest-List gebaut:

```nu
noctarow manifest --tag 45       # vorher je Arch: noctarow push
                                 # → quay.io/metarow/noctarow:45
```

Das Skript baut die Liste aus den bereits in der Registry liegenden
Arch-Images (`docker://…`), nicht aus lokalen Layern. Es lädt also keine
fremde Architektur herunter.

Kontrolle:

```nu
skopeo inspect --raw docker://quay.io/metarow/noctarow:45
| from json | get manifests | select platform.architecture
```

## Alternative: nativ bauen ohne zweite Maschine

Für ein künftiges `arm64`-Ziel: GitHub Actions baut inzwischen kostenlos auf
**arm64-Runnern für öffentliche Repositories**. Ein Workflow mit einer
`matrix` über `ubuntu-24.04` und `ubuntu-24.04-arm` erzeugt beide Images und
die Manifest-List in einem Lauf — ganz ohne lokale Zweitmaschine.

Was du dafür brauchst: den Robot-Token als Repository-Secret. Was du dafür
bekommst: reproduzierbare Builds ohne Zustand aus deiner Werkstatt.

> [!note] Nicht per binfmt emulieren
> `podman build --platform linux/arm64` auf dem x86-Desktop funktioniert mit
> `qemu-user-static`, dauert aber ein Vielfaches. Für ein Image mit
> Qt6-Abhängigkeiten ist das keine gute Zeitinvestition.

## Signieren (optional, aber sinnvoll)

Das Basis-Image ist cosign-signiert — die vielen `sha256-….sig`-Tags im
`skopeo list-tags`-Output sind genau das. Für ein Image, das auf fremden
Rechnern bootet, ist eine eigene Signatur nicht übertrieben:

```bash
cosign generate-key-pair
cosign sign --key cosign.key quay.io/metarow/noctarow:stable
```

Der öffentliche Schlüssel wandert dann ins Image nach
`/usr/etc/containers/policy.json`, damit `bootc upgrade` nur signierte Images
akzeptiert. **Der private Schlüssel gehört nicht ins Repository.**

`.gitignore` sperrt deshalb `cosign.key`, `*.key` und `*.pem` (nachgetragen
am 2026-09-15, die Einträge fehlten vorher trotz dieser Zusage).
