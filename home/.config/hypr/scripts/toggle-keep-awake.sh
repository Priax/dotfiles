#!/usr/bin/env bash

if systemctl --user --quiet is-active keep-awake; then
    systemctl --user stop keep-awake
else
    systemd-run --user --quiet --collect --unit=keep-awake \
        systemd-inhibit --what=idle --who=Bureau --why='Demandé à la main' \
        sleep infinity
fi

pkill -RTMIN+10 waybar
