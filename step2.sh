#!/bin/bash
set -e
mkdir -p ~/rec
cd ~/rec
cp /mnt/d/systema/Desktop/recovery/boot.img ./boot.img
cp /mnt/d/systema/Desktop/recovery/rg35xx-h.dts ./rg35xx-h.dts
if [ ! -d mkbootimg ]; then
  git clone --depth 1 https://android.googlesource.com/platform/system/tools/mkbootimg
fi
xxd -l 16 boot.img
rm -rf unpacked
python3 mkbootimg/unpack_bootimg.py --boot_img boot.img --out unpacked --format=mkbootimg | tee unpack_bootimg.out
echo "=== unpacked tree ==="
ls -la unpacked
echo "=== ramdisk type ==="
file unpacked/ramdisk
