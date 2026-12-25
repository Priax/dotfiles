#!/usr/bin/env bash

makoctl mode -t do-not-disturb >/dev/null
pkill -RTMIN+9 waybar
