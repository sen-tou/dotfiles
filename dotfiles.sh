#!/bin/bash
# ******************************************************************************
# Init script for dotfiles
#
# This script will install and configure everything needed on the system
# It requires an arch/debian based linux distribution using systemd
#
# ******************************************************************************

# throw errors if any
set -e
SSH_DIR="$HOME/.ssh"
temp=$(realpath "$0")
DIR="$(dirname "$temp")"
# Load local config (optional: ohne config wird nur der NAS-Teil übersprungen,
# damit das Setup auf neuen Maschinen nicht komplett abbricht)
if [ -f "$DIR/config" ]; then
    source "$DIR/config"
else
    echo "Hinweis: keine $DIR/config gefunden - fahre mit Standardwerten fort (NAS-Setup wird übersprungen)."
    NAS_HOST="" NAS_USER="" NAS_PORT=""
fi

# Echo a sudo rule for the user to a file in sudoers.d directory
if ! sudo test -f "/etc/sudoers.d/$USER"; then
    echo "$USER ALL=(ALL) NOPASSWD:ALL" | sudo tee "/etc/sudoers.d/$USER" >/dev/null
    sudo chmod 0440 "/etc/sudoers.d/$USER"
    sudo visudo -cf "/etc/sudoers.d/$USER" >/dev/null
fi 

# Setup NAS
mkdir -p "$SSH_DIR"
chmod 0700 "$SSH_DIR"
SSH_FILE="$SSH_DIR/config"
touch "$SSH_FILE" && chmod 0600 "$SSH_FILE"
if [ -n "${NAS_HOST:-}" ]; then
    HOST_STRING="Host $NAS_HOST"
    if ! grep -qF "$HOST_STRING" "$SSH_FILE"; then
        tee -a "$SSH_FILE" <<EOF
$HOST_STRING
    User=$NAS_USER
    Port=$NAS_PORT
    StrictHostKeyChecking=no
    UserKnownHostsFile=/dev/null
EOF
    fi
fi

cd "$DIR"
if command -v apt >/dev/null 2>&1; then
    ./setup/apt.install.sh
elif command -v pacman >/dev/null 2>&1; then
    ./setup/pacman.install.sh
else
    echo "This system does not support package install. Skipping"
fi

# Netzwerk vereinheitlichen: nur NetworkManager aktiv (systemd-networkd stoppen
# und deaktivieren), sshd aktivieren — idempotent, siehe setup/network-services.sh
./setup/network-services.sh

# Optionaler Hyprland-Desktop: INSTALL_HYPRLAND=1 in ./config setzt ihn auf.
# Installiert alle Pakete der hyprland/waybar/dunst-Konfigs und registriert
# die Hyprland-Session im Display-Manager (siehe setup/pacman.hyprland.sh).
if [ "${INSTALL_HYPRLAND:-0}" = "1" ]; then
    ./setup/pacman.hyprland.sh
fi

./stow.sh "$HOME" "$DIR"

# SSH-Agent-Autologin via KWallet installieren, wenn das Skill im
# vibe-config-Sibling-Repo vorhanden ist (Passphrase trägt der User selbst nach)
PROJECTS_DIR="$(dirname "$DIR")"
SKILL_DIR="$PROJECTS_DIR/vibe-config/.vibe/skills/ssh-agent-kwallet-autologin"
if [ -d "$SKILL_DIR" ]; then
    install -m 0755 "$SKILL_DIR/templates/ssh-askpass-kwallet.sh" "$HOME/.local/bin/ssh-askpass-kwallet"
    mkdir -p "$HOME/.config/plasma-workspace/env"
    install -m 0755 "$SKILL_DIR/templates/10-ssh-add-key.sh" "$HOME/.config/plasma-workspace/env/10-ssh-add-key.sh"
    echo "ssh-agent-kwallet-autologin installiert."
    echo "Passphrase einmalig selbst eintragen (niemals durch den Agenten):"
    echo "  read -s pw; printf '%s' \"\$pw\" | secret-tool store --label='SSH key id_ed25519' ssh-key id_ed25519; unset pw"
fi

# pam_kwallet in die PAM-Stacks eintragen (Wallet-Autounlock beim Login) - idempotent
if [ -f "$DIR/setup/pam-kwallet.sh" ]; then
    "$DIR/setup/pam-kwallet.sh" || echo "Warnung: pam-kwallet.sh fehlgeschlagen (root-Rechte fehlen?)"
fi
