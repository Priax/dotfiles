#!/usr/bin/env bash

choice=$(
    printf '%s\n' Verrouiller Veille Déconnexion Redémarrer Éteindre |
        fuzzel --dmenu --lines 5 --width 20 --prompt 'Session '
)

case $choice in
Verrouiller) loginctl lock-session ;;
Veille) systemctl suspend ;;
Déconnexion) hyprctl dispatch 'hl.dsp.exit()' ;;
Redémarrer) systemctl reboot ;;
Éteindre) systemctl poweroff ;;
esac
