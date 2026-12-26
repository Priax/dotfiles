#!/usr/bin/env bash

grid=4

region=$(slurp -b 11111b80 -c cba6f7ff -w 2 -f '%x %y %w %h') || exit 1
read -r x y width height <<<"$region"

left=$((x / grid * grid))
top=$((y / grid * grid))
right=$(((x + width + grid - 1) / grid * grid))
bottom=$(((y + height + grid - 1) / grid * grid))

echo "$left,$top $((right - left))x$((bottom - top))"
