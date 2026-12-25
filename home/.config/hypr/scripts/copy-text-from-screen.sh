#!/usr/bin/env bash

cd "$(dirname "$0")" || exit 1

region=$(./select-region.sh) || exit 0
image=$(mktemp --suffix=.png) || exit 1
trap 'rm -f "$image"' EXIT

read_text() {
    tesseract "$image" - -l fra+eng+chi_sim -c preserve_interword_spaces=1 2>/dev/null |
        sed '/^[[:space:]]*$/d'
}

grim -s 3 -g "$region" "$image"

title='QR code copié'
text=$(zbarimg --quiet --raw "$image" 2>/dev/null)

if [[ -z $text ]]; then
    title='Texte copié'
    text=$(read_text)
fi

if [[ -z $text ]]; then
    notify-send 'Rien de lisible dans cette zone'
    exit 0
fi

printf '%s' "$text" | wl-copy

if [[ ! $text =~ ^https?://[^[:space:]]+$ ]]; then
    notify-send "$title" "${text:0:200}"
    exit 0
fi

clicked=$(notify-send -A default=Ouvrir "$title" "$text"$'\nCliquez ici pour ouvrir')

if [[ $clicked == default ]]; then
    xdg-open "$text"
fi
