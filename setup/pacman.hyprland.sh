#!/usr/bin/env bash
# ******************************************************************************
# Optional Hyprland desktop session for Arch-based systems.
#
# Installs every package the hyprland/waybar/dunst stow packages configure and
# makes Hyprland selectable as a session in the display manager
# (SDDM / plasma-login-manager read /usr/share/wayland-sessions).
#
# Idempotent: safe to run on a fresh machine or repeatedly.
# Usage: ./setup/pacman.hyprland.sh   (run as normal user, not root)
# ******************************************************************************
set -Eeuo pipefail

die() {
    printf 'Fehler: %s\n' "$*" >&2
    exit 1
}

command -v pacman >/dev/null 2>&1 || die "Dieses Skript benötigt Arch Linux oder eine Arch-basierte Distribution."
[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten, nicht mit sudo."

user=$(id -un)
home=$(getent passwd "$user" | cut -d: -f6)
[[ -n $home && -d $home ]] || die "Home-Verzeichnis für '$user' wurde nicht gefunden."

sudo -v

# yay installieren, falls es noch fehlt (für optionale AUR-Pakete)
if ! command -v yay >/dev/null 2>&1; then
    tmpdir=$(mktemp -d)
    trap 'rm -rf "$tmpdir"' EXIT
    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (
        cd "$tmpdir/yay"
        makepkg -si --noconfirm
    )
fi

# Paketnamen ändern sich gelegentlich in den Repos (z.B. adw-gtk3 ->
# adw-gtk-theme, ttf-caskaydia-cove-nerd-font -> ttf-cascadia-code-nerd):
# ersten Namen nehmen, der im Repo oder AUR auffindbar ist.
pick_pkg() {
    local p
    for p in "$@"; do
        if pacman -Si "$p" >/dev/null 2>&1 || yay -Ss "^${p}\$" >/dev/null 2>&1; then
            printf '%s' "$p"
            return 0
        fi
    done
    printf '%s' "$1"
}
GTK_THEME_PKG=$(pick_pkg adw-gtk-theme adw-gtk3)
NERD_FONT_PKG=$(pick_pkg ttf-cascadia-code-nerd ttf-caskaydia-cove-nerd-font)

# Pakete, die die dotfiles unter hyprland/, waybar/ und dunst/ voraussetzen:
#   hyprland + ecosystem (idle/lock/paper), waybar, dunst, wofi (launcher),
#   yazi (file manager, läuft im Terminal), hyprshot/slurp (screenshots),
#   xdg-desktop-portal-hyprland (screen sharing), polkit-gnome (auth agent),
#   qt6ct + adw-gtk3-theme (GTK/Qt theming), qt5-wayland/qt6-wayland (Qt-Apps
#   nativ auf Wayland, laut https://wiki.hypr.land/useful-utilities/must-have/),
#   wireplumber (audio), brightnessctl,
#   playerctl (media keys), CaskaydiaCove Nerd Font, wl-clipboard, xdg-user-dirs
yay -S --needed --noconfirm \
    hyprland \
    hypridle \
    hyprlock \
    hyprpaper \
    waybar \
    dunst \
    libnotify \
    wofi \
    yazi \
    hyprshot \
    slurp \
    wl-clipboard \
    jq \
    xdg-desktop-portal \
    xdg-desktop-portal-hyprland \
    polkit-gnome \
    qt6ct \
    qt5-wayland \
    qt6-wayland \
    "$GTK_THEME_PKG" \
    wireplumber \
    pipewire-pulse \
    brightnessctl \
    playerctl \
    "$NERD_FONT_PKG" \
    xdg-user-dirs

# Screen-sharing portals als User-Services aktivieren (falls die Units existieren)
systemctl --user enable xdg-desktop-portal.service 2>/dev/null || true
systemctl --user enable xdg-desktop-portal-hyprland.service 2>/dev/null || true

# Wallpaper-Verzeichnis anlegen (dynamic-wallpaper.sh und hyprpaper brauchen es)
wallpaper_dir="$(xdg-user-dir PICTURES)/Wallpapers"
mkdir -p "$wallpaper_dir"
if [ -z "$(ls -A "$wallpaper_dir" 2>/dev/null)" ]; then
    printf 'Hinweis: %s ist leer - Wallpapers dort ablegen, damit hyprpaper sie rotiert.\n' "$wallpaper_dir"
fi

# Helper-Skripte ausführbar machen (nach dem stow eigentlich überflüssig)
if [ -d "$home/.config/hypr" ]; then
    chmod +x "$home"/.config/hypr/*.sh 2>/dev/null || true
fi

# Hyprland bringt eine Wayland-Session-Datei mit, die SDDM/plasma-login-manager
# automatisch im Session-Menü anzeigt.
if [ -f /usr/share/wayland-sessions/hyprland.desktop ]; then
    printf '\nFertig. Hyprland ist als Session verfügbar: %s\n' /usr/share/wayland-sessions/hyprland.desktop
    printf 'Neustart (oder Neustart des Display-Managers), dann im Login-Manager "Hyprland" auswählen.\n'
    printf 'Die KDE/Plasma-Session bleibt der Standard - Hyprland ist nur eine optionale Auswahl.\n'
else
    die "hyprland.desktop wurde nicht in /usr/share/wayland-sessions gefunden - bitte hyprland-Paket prüfen."
fi
