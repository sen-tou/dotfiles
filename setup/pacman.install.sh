#!/usr/bin/env bash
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

# sudo-Ticket vor jedem längeren sudo-Block auffrischen
sudo -v

# Werkzeuge für yay, GitHub-Downloads und Builds
sudo pacman -S --needed --noconfirm base-devel git curl

# yay installieren, falls es noch fehlt
if ! command -v yay >/dev/null 2>&1; then
    tmpdir=$(mktemp -d)
    trap 'rm -rf "$tmpdir"' EXIT

    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (
        cd "$tmpdir/yay"
        makepkg -si --noconfirm
    )
fi

command -v yay >/dev/null 2>&1 || die "yay ist nach der Installation nicht verfügbar."

# Paketnamen ändern sich gelegentlich in den Repos bzw. sind nicht auf jeder
# Architektur verfügbar (ghostty z.B. nicht auf aarch64). pick_pkg nimmt den
# ersten Namen, der im Repo oder AUR auffindbar ist.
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

# Kernpakete. Das Terminal ist absichtlich nicht dabei: fehlt ein Paket
# (z.B. ghostty auf aarch64), bricht eine Sammelinstallation komplett ab und
# zsh & Co. fehlen dann auch.
core_pkgs=(
    stow tmux keepassxc htop fzf wl-clipboard ttf-liberation-mono-nerd
    neovim ripgrep git-delta docker docker-compose zsh zoxide starship
    direnv mise zsh-syntax-highlighting libsecret-tools kwallet-pam
    bat fd eza
)
if ! yay -S --needed --noconfirm "${core_pkgs[@]}"; then
    printf 'Warnung: Sammelinstallation fehlgeschlagen, versuche Pakete einzeln...\n' >&2
    for p in "${core_pkgs[@]}"; do
        yay -S --needed --noconfirm "$p" || printf 'Warnung: %s nicht installiert\n' "$p" >&2
    done
fi

# Terminal: kitty bevorzugt, ghostty als Fallback (hyprland.conf startet
# ~/.local/bin/terminal, das zur Laufzeit das vorhandene Terminal wählt)
terminal_pkg=$(pick_pkg kitty ghostty)
yay -S --needed --noconfirm "$terminal_pkg" \
    || die "Weder kitty noch ghostty verfügbar - bitte Terminal manuell installieren."

# Nerd Font für kitty/vscode (CaskaydiaCove Nerd Font)
nerd_font_pkg=$(pick_pkg ttf-cascadia-code-nerd ttf-caskaydia-cove-nerd-font)
yay -S --needed --noconfirm "$nerd_font_pkg" \
    || printf 'Warnung: Nerd Font %s nicht gefunden\n' "$nerd_font_pkg" >&2

# sudo-Ticket kann nach der langen Installation abgelaufen sein
sudo -v

# Docker beim Systemstart starten
sudo systemctl enable --now docker.service

# Zugriff auf Docker für den aktuellen Benutzer
sudo usermod -aG docker "$user"

# zsh als Login-Shell setzen
zsh_path=$(command -v zsh) || die "zsh wurde nicht gefunden."
[[ -x $zsh_path ]] || die "Die gefundene zsh ist nicht ausführbar: $zsh_path"

if ! grep -Fxq "$zsh_path" /etc/shells; then
    printf '%s\n' "$zsh_path" | sudo tee -a /etc/shells >/dev/null
fi

current_shell=$(getent passwd "$user" | cut -d: -f7)
if [[ $current_shell != "$zsh_path" ]]; then
    sudo usermod --shell "$zsh_path" "$user"
fi

# Oh My Zsh installieren, ohne eine weitere Shell-Änderung anzustoßen
if [[ ! -d "$home/.oh-my-zsh" ]]; then
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
        "" --unattended --keep-zshrc
fi

zsh_custom=${ZSH_CUSTOM:-"$home/.oh-my-zsh/custom"}
mkdir -p "$zsh_custom/plugins"

# Plugins
if [[ ! -d "$zsh_custom/plugins/zsh-autosuggestions/.git" ]]; then
    git clone https://github.com/zsh-users/zsh-autosuggestions \
        "$zsh_custom/plugins/zsh-autosuggestions"
fi

if [[ ! -d "$zsh_custom/plugins/F-Sy-H/.git" ]]; then
    git clone https://github.com/z-shell/F-Sy-H.git \
        "$zsh_custom/plugins/F-Sy-H"
fi

if [[ ! -d "$zsh_custom/plugins/zsh-syntax-highlighting/.git" ]]; then
    git clone https://github.com/zsh-users/zsh-syntax-highlighting \
        "$zsh_custom/plugins/zsh-syntax-highlighting"
fi

# Tmux Plugin Manager
mkdir -p "$home/.tmux/plugins"
if [[ ! -d "$home/.tmux/plugins/tpm/.git" ]]; then
    git clone https://github.com/tmux-plugins/tpm \
        "$home/.tmux/plugins/tpm"
fi

# VSCode (code-oss nutzt Open VSX, offizielles code den MS Marketplace):
# Blueberry-Banana-Theme installieren, das zum blueberry_banana.theme passt.
# Die settings.json mit "workbench.colorTheme" kommt per stow aus dem
# vscode/-Paket dieses Repos.
for editor in code-oss code; do
    if command -v "$editor" >/dev/null 2>&1; then
        if ! "$editor" --list-extensions 2>/dev/null | grep -qix 'pshershov.blueberry-banana'; then
            "$editor" --install-extension pshershov.blueberry-banana \
                || echo "Warnung: Blueberry-Banana-Theme konnte nicht für $editor installiert werden."
        fi
    fi
done

printf '\nFertig. Melde dich ab und wieder an, damit die neue Shell und Docker-Gruppenmitgliedschaft greifen.\n'
