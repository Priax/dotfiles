#!/usr/bin/env bash

monitor_count=$(hyprctl monitors all | grep -c '^Monitor')

if ((monitor_count < 2)); then
    notify-send Écrans "Aucun écran externe n'est branché"
    exit
fi

choice=$(
    printf '%s\n' \
        'Sur la droite' \
        'Sur la gauche' \
        'Dupliquer' \
        'Écran externe seul' |
        fuzzel --dmenu --lines 4 --width 30 --prompt 'Écran externe '
)

case $choice in
*droite*) layout=right ;;
*gauche*) layout=left ;;
Dupliquer) layout=mirror ;;
*seul) layout=external-only ;;
*) exit ;;
esac

hyprctl eval "choose_monitor_layout('$layout')"
