#!/usr/bin/env bash

cd "$(dirname "$0")" || exit 1

folder="$HOME/Images/Copies d'écran"
file="$folder/$(date +%Y%m%d_%H%M%S).png"

annotate() {
    satty \
        --filename "$file" \
        --output-filename "${file%.png}_annoté.png" \
        --copy-command wl-copy \
        --initial-tool arrow \
        --actions-on-enter save-to-clipboard,save-to-file,exit \
        --disable-notifications
}

grim_options=()

if [[ -n $1 ]]; then
    region=$(./select-region.sh) || exit 0
    grim_options=(-g "$region")
fi

mkdir -p "$folder"
grim "${grim_options[@]}" "$file" || exit 1
wl-copy <"$file"

if [[ $1 == annotate ]]; then
    annotate
    exit
fi

clicked=$(notify-send -A default=Annoter -i "$file" 'Capture copiée' "Cliquez ici pour l'annoter")

if [[ $clicked == default ]]; then
    annotate
fi
