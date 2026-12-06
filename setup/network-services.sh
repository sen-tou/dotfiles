#!/usr/bin/env bash
# ******************************************************************************
# Network services: exactly one network manager — NetworkManager.
#
# archinstall-based installs often enable systemd-networkd AND NetworkManager.
# Both then run DHCP on the same NIC -> two IPs and two equal-metric default
# routes on one interface, which shows up as flaky per-flow connectivity.
# NetworkManager is the one that integrates with Plasma (plasma-nm), handles
# Wi-Fi/VPN on laptops and works unchanged under Hyprland, so networkd is
# stopped and disabled here. sshd gets enabled so the machine is reachable.
#
# Idempotent: safe on a fresh machine and on repeated runs.
# Usage: ./setup/network-services.sh   (run as normal user, not root)
# ******************************************************************************
set -Eeuo pipefail

die() {
    printf 'Fehler: %s\n' "$*" >&2
    exit 1
}

command -v systemctl >/dev/null 2>&1 || die "Dieses Skript benötigt systemd."
[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten, nicht mit sudo."

# sudo-Ticket auffrischen
sudo -v

# Pakete sicherstellen (Arch); /etc/systemd/network/*.network bleiben liegen,
# sind ohne laufenden networkd inaktiv.
if command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm networkmanager openssh
fi

sudo systemctl enable --now NetworkManager.service

# networkd runterfahren: erst die Sockets stoppen, sonst startet die
# Socket-Aktivierung den Dienst sofort wieder ("triggering units still active")
sudo systemctl stop systemd-networkd.socket systemd-networkd-varlink.socket \
    systemd-networkd-varlink-metrics.socket systemd-networkd-resolve-hook.socket \
    systemd-networkd.service systemd-networkd-wait-online.service \
    systemd-network-generator.service 2>/dev/null || true
sudo systemctl disable systemd-networkd.socket systemd-networkd-varlink.socket \
    systemd-networkd-varlink-metrics.socket systemd-networkd-resolve-hook.socket \
    systemd-networkd.service systemd-networkd-wait-online.service \
    systemd-network-generator.service 2>/dev/null || true

sudo systemctl enable --now sshd.service
if command -v ufw >/dev/null 2>&1 && sudo systemctl is-active --quiet ufw.service; then
    sudo ufw allow 22/tcp 2>/dev/null || true
fi

echo "Fertig: NetworkManager aktiv, systemd-networkd gestoppt+deaktiviert, sshd aktiv."
echo "Falls 'ip addr' auf dem NIC noch eine zweite IP zeigt (Rest-Lease eines bereits"
echo "gelaufenen networkd): einmal rebooten — danach ist NetworkManager der einzige DHCP-Client."
