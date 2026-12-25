#!/usr/bin/env bash

wallpapers=~/Images/wallpapers
state=~/.local/state/bureau
thumbnails=~/.cache/bureau/thumbnails
plain="$state/plain.png"

is_animated() {
    [[ ${1,,} =~ \.(gif|mp4|webm|mkv)$ ]]
}

first_frame() {
    local thumbnail="$thumbnails/${1##*/}.jpg"

    if [[ ! $thumbnail -nt $1 ]]; then
        ffmpeg -nostdin -loglevel error -y -i "$1" -frames:v 1 "$thumbnail" || return 1
    fi

    printf '%s\n' "$thumbnail"
}

random_wallpaper() {
    find -L "$wallpapers" -maxdepth 1 -type f -iregex '.*\.\(jpe?g\|png\|webp\)' 2>/dev/null |
        grep -vxF -- "$current" |
        shuf -n 1
}

download() {
    local file="$wallpapers/${1##*/}"

    if [[ ! -f $file ]]; then
        mkdir -p "$wallpapers"

        if ! curl -sfL --proto '=https' --max-time 60 -o "$file.part" "$1"; then
            rm -f "$file.part"
            notify-send 'Fond non téléchargé' "${1##*/}"
            return 1
        fi

        mv "$file.part" "$file"
    fi

    printf '%s\n' "$file"
}

# Sans image, ni la barre ni le verrouillage n'auraient de couleurs
plain_wallpaper() {
    ffmpeg -nostdin -loglevel error -y -f lavfi -i 'color=0x5e5791:size=1920x1080' -frames:v 1 "$plain" || return 1
    printf '%s\n' "$plain"
}

fit_mode_of() {
    local mode=cover saved path

    while read -r saved path; do
        [[ $path == "$1" ]] && mode=$saved
    done < <(cat "$state/fit-modes" 2>/dev/null)

    printf '%s\n' "$mode"
}

show_animated() {
    local options='no-audio loop hwdec=auto'
    [[ $fit_mode == cover ]] && options+=' panscan=1.0'

    pkill hyprpaper
    setsid -f mpvpaper --auto-pause --auto-mode MAX -o "$options" '*' "$1" >/dev/null 2>&1
}

show_still() {
    if pgrep hyprpaper >/dev/null; then
        hyprctl hyprpaper wallpaper ",$1,$fit_mode" >/dev/null
    else
        setsid -f hyprpaper >/dev/null 2>&1
    fi
}

mkdir -p "$state" "$thumbnails"
current=$(cat "$state/wallpaper" 2>/dev/null)
[[ $current == "$plain" ]] && current=''

case $1 in
'')
    wallpaper=${current:-$wallpapers/niko_space.jpg}
    ;;
random)
    wallpaper=$(random_wallpaper)
    ;;
fit)
    wallpaper=${current:-$plain}
    printf '%s %s\n' "$2" "$wallpaper" >>"$state/fit-modes"
    ;;
download)
    wallpaper=$(download "$2") || exit 1
    ;;
thumbnails)
    for file in "$wallpapers"/*; do
        is_animated "$file" && first_frame "$file" >/dev/null
    done
    exit 0
    ;;
*)
    wallpaper=$1
    ;;
esac

[[ -f $wallpaper ]] || wallpaper=$(random_wallpaper)
[[ -f $wallpaper ]] || wallpaper=$current
[[ -f $wallpaper ]] || wallpaper=$(plain_wallpaper) || exit 1

still=$wallpaper
if is_animated "$wallpaper"; then
    still=$(first_frame "$wallpaper") || exit 1
fi

matugen image "$still" --mode light --source-color-index 0 --quiet || exit 1

fit_mode=$(fit_mode_of "$wallpaper")
printf '%s\n' "$wallpaper" >"$state/wallpaper"
printf '%s\n' "$still" >"$state/still-image"
printf '%s\n' "$fit_mode" >"$state/fit-mode"
printf "\$fit_mode = %s\n" "$fit_mode" >>"$state/hypr.conf"

pkill mpvpaper
if is_animated "$wallpaper"; then
    show_animated "$wallpaper"
else
    show_still "$wallpaper"
fi

hyprctl reload >/dev/null
makoctl reload

if [[ $wallpaper == "$plain" ]]; then
    notify-send "Aucun fond d'écran" "Ajoutez des images dans ${wallpapers/#$HOME/\~}"
fi

exit 0
