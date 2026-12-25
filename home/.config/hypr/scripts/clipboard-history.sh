#!/usr/bin/env bash

list_entries() {
    cliphist list | sed -E 's/\[\[ binary data (.*) \]\]/Image (\1)/'
    printf 'clear\tTout effacer\n'
}

choice=$(list_entries | fuzzel --dmenu --with-nth 2 --only-match --width 70 --prompt '󰅌  ')

case $choice in
'') ;;
clear*) cliphist wipe ;;
*) cliphist decode <<<"$choice" | wl-copy ;;
esac
