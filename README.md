# Dotfiles

My dotfiles I am using. It has a dependency on Arch.

I have multiple machines and they get different configs. I achieve this by naming the machines
and running the script based on the arch.

Running:

1. Copy config.skeleton to config and change the vars as needed
2. run  `./dotfiles.sh` to let it run

I'll add more information as I please. **Please do not run this script without checking what every moving part does. It is tailored to my setup.**

## Fresh machine (full replication)

1. `git clone <this repo> ~/projects/dotfiles`
2. `cp config.skeleton config` and fill in the vars (`NAS_*`, optionally `INSTALL_HYPRLAND=1`)
3. `./dotfiles.sh` — installs base packages (pacman/yay), optionally Hyprland, stows all configs
4. Reboot, log in. Done.

## Network services (NetworkManager only)

archinstall-based installs often enable **both** `systemd-networkd` and
`NetworkManager`. Both then run DHCP on the same NIC, leaving two IPs and two
equal-metric default routes on one interface — that shows up as flaky
per-connection failures. This repo standardizes on **NetworkManager**: it
integrates with Plasma (plasma-nm), handles Wi-Fi/VPN on laptops, and works
unchanged under Hyprland (nm-applet is optional there; networking itself is a
system service).

`./dotfiles.sh` runs `setup/network-services.sh` on every machine; standalone:

```sh
./setup/network-services.sh
```

It installs `networkmanager` + `openssh`, enables NetworkManager and sshd,
stops and disables all systemd-networkd units (sockets first, so
socket-activation can't restart it), and adds `ufw allow 22` if ufw is active.
Idempotent — safe on a fresh machine and on repeat runs. If `ip addr` still
shows a second IP on the NIC right after running it (leftover lease from a
previously running networkd), reboot once: with networkd disabled,
NetworkManager is then the only DHCP client.

## Hyprland as optional desktop session

Hyprland is **not** installed by default. To get it as a selectable session in the
login manager (SDDM / plasma-login-manager), either set `INSTALL_HYPRLAND=1` in
`config` before running `./dotfiles.sh`, or run manually:

```sh
./setup/pacman.hyprland.sh
```

This installs everything the `hyprland/`, `waybar/` and `dunst/` configs use
(hyprland, hypridle, hyprlock, hyprpaper, waybar, dunst, wofi, yazi, hyprshot,
xdg-desktop-portal-hyprland, polkit-gnome, qt6ct, adw-gtk3, wireplumber,
brightnessctl, playerctl, CaskaydiaCove Nerd Font, ...) and creates the
wallpaper dir (`$(xdg-user-dir PICTURES)/Wallpapers` — drop wallpapers there for
the 5-minute rotation in `dynamic-wallpaper.sh`).

The `hyprland` package ships `/usr/share/wayland-sessions/hyprland.desktop`, which
SDDM-based login managers list automatically. After a reboot, pick **Hyprland**
in the session menu at login. Plasma/X11 stays the default session.

Per-machine tweaks (only place that differs between machines):

- `hyprland/.config/hypr/hyprland.lua` — the `hl.monitor(...)` entries for named
  outputs (Hyprland >= 0.57 reads only the Lua config; `hyprland.conf` is ignored).
  The first entry with `output = ""` is a fallback that covers any other machine
  (e.g. the laptop). Workspace-to-monitor rules for unknown outputs are ignored.
- waybar auto-detects the network interface; force one with `"interface": "e*"` if needed.

## Theming

`hyprland/.config/hypr/blueberry_banana.theme` is the single source for the
blueberry palette. It is sourced by `hyprland.conf` and `hyprlock.conf`, and
`export-theme.py` (run `export-theme.sh` from the repo root) regenerates
`colors.css` (CSS variables) and `waybar/.config/waybar/colors.css_waybar`.

Kitty uses the explicit `background`/`palette` values in
`kitty/.config/kitty/kitty.conf`, which match the `Banana Blueberry` palette
exactly. VSCode gets the matching **Blueberry Banana** theme
(`pshershov.blueberry-banana`, installed by `setup/pacman.install.sh` for
code-oss/code) plus `workbench.colorTheme` from the stowed `vscode/` package
(`~/.config/Code - OSS/User/settings.json` / `~/.config/Code/User/settings.json`).
