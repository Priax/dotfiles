#!/usr/bin/env bash

if [[ $(hyprctl hyprsunset identity get) == false ]]; then
    hyprctl hyprsunset identity
    notify-send -t 2000 'Couleurs normales'
else
    hyprctl hyprsunset temperature 4500
    notify-send -t 2000 'Lumière douce'
fi
