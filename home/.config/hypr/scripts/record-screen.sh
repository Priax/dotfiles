#!/usr/bin/env bash

cd "$(dirname "$0")" || exit 1

folder="$HOME/Vidéos/Copies d'écran"
file="$folder/$(date +%Y%m%d_%H%M%S).mp4"

refresh_bar() {
    pkill -RTMIN+8 waybar
}

pkill -INT -x wf-recorder && exit 0

choice=$(
    printf '%s\n' 'Zone' 'Zone avec le son' 'Écran' 'Écran avec le son' |
        fuzzel --dmenu --lines 4 --width 24 --prompt 'Enregistrer '
)

case $choice in
Zone*)
    region=$(./select-region.sh) || exit 0
    options=(-g "$region")
    ;;
Écran*)
    monitor=$(hyprctl activeworkspace | sed -n 's/.* on monitor \(.*\):$/\1/p')
    options=(-o "$monitor")
    ;;
*)
    exit 0
    ;;
esac

if [[ $choice == *son ]]; then
    speakers=$(wpctl inspect @DEFAULT_AUDIO_SINK@ | sed -n 's/.*node\.name = "\(.*\)"/\1/p')
    options+=("--audio=$speakers.monitor")
fi

mkdir -p "$folder"
(sleep 0.5 && refresh_bar) &

wf-recorder "${options[@]}" -f "$file" -F 'crop=trunc(iw/2)*2:trunc(ih/2)*2' -x yuv420p
refresh_bar

if [[ ! -s $file ]]; then
    notify-send -u critical "L'enregistrement a échoué"
    exit 1
fi

clicked=$(notify-send -A default=Ouvrir 'Enregistrement terminé' "${file##*/}"$'\nCliquez ici pour le voir')

if [[ $clicked == default ]]; then
    xdg-open "$file"
fi
