#!/bin/bash
set -e
cd ~/rec
if [ ! -d lvgl ]; then git clone --depth 1 -b release/v8.3 https://github.com/lvgl/lvgl.git lvgl; fi
if [ ! -d lv_drivers ]; then git clone --depth 1 -b release/v8.3 https://github.com/lvgl/lv_drivers.git lv_drivers; fi
echo "=== versions ==="
git -C lvgl describe --tags --always 2>/dev/null || true
git -C lv_drivers describe --tags --always 2>/dev/null || true
echo "=== evdev header ==="
sed -n '1,80p' lv_drivers/indev/evdev.h
echo "=== evdev rel handling ==="
grep -n "REL_\|ABS_\|evdev_set_file\|static void evdev_read\|KEY_" lv_drivers/indev/evdev.c | head -60
