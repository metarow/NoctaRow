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

# --- Schicht 1b: Anmeldebildschirm (greetd + Noctalia Greeter) ---
# greetd kommt aus Fedora, der Greeter gibt es nur in Terra. Das Repo gilt
# nur fuer diesen Aufruf und nur fuer dieses eine Paket; im Image bleibt
# keine Repo-Datei zurueck.
RUN FEDORA=$(rpm -E %fedora) \
    && dnf install -y \
        --repofrompath="terra,https://repos.fyralabs.com/terra${FEDORA}" \
        --setopt=terra.gpgcheck=1 \
        --setopt=terra.repo_gpgcheck=1 \
        --setopt=terra.gpgkey="https://repos.fyralabs.com/terra${FEDORA}/key.asc" \
        --setopt=terra.includepkgs=noctalia-greeter \
        greetd noctalia-greeter \
    && dnf clean all \
    && rm -rf /var/cache/libdnf5 /var/cache/dnf \
        /var/lib/greetd /var/lib/noctalia-greeter

# Benutzer greetd nach /usr/lib verschieben (nss-altfiles, wie sddm). In
# /etc/passwd kaeme er auf Rechnern mit lokal geaenderter Datei nicht an,
# und der Anmeldebildschirm bliebe aus.
RUN set -eu; \
    for f in passwd group; do \
        if grep -q '^greetd:' /etc/$f; then \
            grep '^greetd:' /etc/$f >> /usr/lib/$f; \
            sed -i '/^greetd:/d' /etc/$f; \
        fi; \
        grep -q '^greetd:' /usr/lib/$f; \
    done; \
    sed -i '/^greetd:/d' /etc/shadow /etc/gshadow; \
    getent passwd greetd; getent group greetd

# --- Schicht 2: Build-Toolchain für Homebrew (read-only in /usr) ---
# brew selbst landet zur Laufzeit in /var/home/linuxbrew, nie im Image.
RUN dnf -y install \
        @development-tools \
        gcc gcc-c++ make \
        procps-ng curl file git \
        libxcrypt-compat \
    && dnf clean all \
    && rm -rf /var/cache/libdnf5 /var/cache/dnf

# --- Schicht 3: Overlay (Sway, foot, greetd, tmpfiles, Bootstrap, Wrapper) ---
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

# Login-Manager: greetd statt SDDM. SDDM bleibt vorerst als Rueckweg
# installiert (`systemctl disable greetd`, `systemctl enable --force sddm`).
RUN systemctl disable sddm.service \
    && systemctl enable --force greetd.service \
    && test "$(basename "$(readlink /etc/systemd/system/display-manager.service)")" = greetd.service \
    && test -x /usr/bin/noctalia-greeter-session \
    && grep -qx 'user = "greetd"' /etc/greetd/config.toml \
    && test -z "$(find /etc/yum.repos.d -iname '*terra*')"

# Sway-Umgebung: append, nicht ersetzen -- start-sway sourct /etc/sway/environment.
RUN cat /usr/share/noctarow/environment.noctarow >> /etc/sway/environment

# Qualitätssicherung
RUN bootc container lint

LABEL org.opencontainers.image.title="Noctarow" \
      org.opencontainers.image.description="Fedora Sway Atomic + Noctalia + Homebrew-Toolchain (nushell/helix via brew)" \
      org.opencontainers.image.vendor="MetaRow Software UG" \
      containers.bootc="1"
