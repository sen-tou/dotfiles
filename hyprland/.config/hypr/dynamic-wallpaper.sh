#!/usr/bin/env bash

# XDG-Pictures-Verzeichnis (locale-unabhängig, z.B. ~/Pictures oder ~/Bilder)
WALLPAPER_DIR="$(xdg-user-dir PICTURES)/Wallpapers"

if [ ! -d "$WALLPAPER_DIR" ]; then
    echo "dynamic-wallpaper: $WALLPAPER_DIR existiert nicht - lege Wallpapers dort ab." >&2
    exit 1
fi

while true; do
    CURRENT_WALL=$(hyprctl hyprpaper listloaded)

    # Get a random wallpaper that is not the current one
    WALLPAPER=$(find "$WALLPAPER_DIR" -type f ! -name "$(basename "$CURRENT_WALL")" | shuf -n 1)

    # No (other) wallpaper found -> wait and retry instead of reloading nothing
    if [ -z "$WALLPAPER" ]; then
        sleep 300
        continue
    fi

    # Apply the selected wallpaper
    hyprctl hyprpaper reload ,"$WALLPAPER"

    # Wait for 5 minutes (300 seconds)
    sleep 300
done
