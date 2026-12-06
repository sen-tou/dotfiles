# Keybinds (hyprland.conf)

`$mainMod` = **SUPER** (Windows-Taste). Alle Angaben beziehen sich auf die `hyprland.conf` in diesem Verzeichnis.

Hinweis: Hyprland >= 0.50 lädt `hyprland.lua` vorrangig vor `hyprland.conf`. Die vorhandene `hyprland.lua` ist der autogenerierte Beispiel-Config (gelbe Warnung!). Um die echte Config zu nutzen: `mv hyprland.lua hyprland.lua.example`.

## Apps & Fenster

- SUPER + Enter — Terminal (kitty)
- SUPER + F — Browser (chromium)
- SUPER + E — Dateimanager (yazi im Terminal)
- SUPER + R — App-Launcher (wofi)
- SUPER + Q — aktives Fenster schließen
- SUPER + M — Hyprland beenden
- SUPER + V — Fenster floatend umschalten
- SUPER + P — Pseudotiling umschalten (dwindle)
- SUPER + J — Split-Richtung wechseln (dwindle)
- SUPER + L — Bildschirm sperren (hyprlock)
- SUPER + G — Gamemode umschalten (Animationen/Gaps aus)
- SUPER + B — waybar neu laden (SIGUSR2)
- SUPER + Druck — Screenshot (Region auswählen, hyprshot)

## Fokus & Workspaces

- SUPER + SHIFT + H / J / K / L — Fokus nach links / unten / oben / rechts
- SUPER + 1–0 — Workspace 1–10 wechseln
- SUPER + SHIFT + 1–0 — Fenster auf Workspace 1–10 verschieben
- SUPER + S — Scratchpad (special workspace) ein-/ausblenden
- SUPER + SHIFT + S — Fenster ins Scratchpad verschieben
- SUPER + Mausrad hoch/runter — nächster / vorheriger Workspace

## Maus

- SUPER + linke Maustaste ziehen — Fenster verschieben
- SUPER + rechte Maustaste ziehen — Fenstergröße ändern

## Media & Hardware (ohne Modifier)

- XF86AudioRaise/LowerVolume, XF86AudioMute, XF86AudioMicMute — Lautstärke / Stummschaltung (wpctl)
- XF86MonBrightnessUp/Down — Helligkeit (brightnessctl)
- XF86AudioNext / Play / Pause / Prev — Medienwiedergabe (playerctl)

## Workspace-Regeln (automatisch)

Über `windowrulev2` landen Apps automatisch auf festen Workspaces: Ghostty→1, VS Code→2, Yazi→3, Discord→4, Firefox→5, Spotify→6, Steam→7, Steam-App/Steam-Freunde→9.
