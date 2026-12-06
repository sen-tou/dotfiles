#!/usr/bin/env bash
# pam_kwallet in alle relevanten PAM-Stacks eintragen, damit KWallet beim Login
# automatisch entsperrt wird (TTY-Login, Display-Manager, hyprlock).
# Idempotent: bestehende Eintraege bleiben, Dateien werden vor dem Patch gebackupt.
# system-login/system-auth werden absichtlich nicht angefasst (sudo/sshd-Side-Effects).
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    exec sudo "$0" "$@"
fi

module=""
for d in /usr/lib/security /usr/lib/*/security; do
    m=$(ls "$d"/pam_kwallet*.so 2>/dev/null | head -n 1)
    [[ -n $m ]] && { module=$(basename "$m"); break; }
done
if [[ -z $module ]]; then
    echo "Fehler: pam_kwallet-Modul nicht gefunden - bitte kwallet-pam installieren." >&2
    exit 1
fi

targets=(sddm sddm-greeter plasmalogin greetd ly lightdm lightdm-autologin login hyprlock)
patched=0
for name in "${targets[@]}"; do
    f="/etc/pam.d/$name"
    [[ -f $f ]] || continue
    if grep -q "$module" "$f"; then
        echo "ok (bereits verdrahtet): $f"
        continue
    fi
    cp -a "$f" "$f.kwallet.bak"
    {
        echo ""
        echo "# KWallet auto-unlock at login (dotfiles setup/pam-kwallet.sh)"
        echo "auth    optional $module"
        echo "session optional $module auto_start"
    } >> "$f"
    echo "patched: $f (Backup: $f.kwallet.bak)"
    patched=1
done

if [[ $patched -eq 0 ]]; then
    echo "nichts zu tun."
else
    echo "Fertig. pam_kwallet entsperrt die Wallet beim naechsten Login automatisch."
fi
