#!/bin/bash
set -e
SRC=/mnt/c/Users/ivan/AppData/Local/Temp/opencode/rec
cd /root/rec

rm -rf buildsrc
mkdir -p buildsrc
cp "$SRC"/*.c "$SRC"/*.h buildsrc/
cp "$SRC"/*.sh buildsrc/

echo "=== compile ==="
mkdir -p out
AARCH64=aarch64-linux-gnu-gcc
LVS=$(find lvgl/src -name '*.c' | sort)
$AARCH64 -static -O2 -DLV_CONF_INCLUDE_SIMPLE \
    -Ibuildsrc -I. -Ilvgl -Ilv_drivers \
    buildsrc/main.c $LVS \
    lv_drivers/display/fbdev.c lv_drivers/indev/evdev.c \
    -o out/recovery-ui -lm -lpthread
$AARCH64 -static -O2 -o out/keycheck buildsrc/keycheck.c
$AARCH64 -static -O2 -o out/reboot2 buildsrc/reboot2.c
aarch64-linux-gnu-strip --strip-all out/recovery-ui out/keycheck out/reboot2
ls -l out
file out/recovery-ui out/keycheck out/reboot2

echo "=== assemble recovery tree ==="
REC=rd/recovery
rm -rf "$REC"
mkdir -p "$REC/bin"
cp out/recovery-ui out/keycheck out/reboot2 "$REC/bin/"
cp buildsrc/start.sh buildsrc/lib.sh buildsrc/backup.sh buildsrc/restore.sh buildsrc/flash.sh buildsrc/ums.sh "$REC/"
chmod 755 "$REC"/*.sh "$REC"/bin/*
chmod 644 "$REC/lib.sh"

echo "=== patch init ==="
cp pristine/init rd/init
python3 - <<'PY'
p='/root/rec/rd/init'
s=open(p).read()
block = """# ROC OS recovery: hold L1+R1 at boot or pass 'recovery' on the kernel cmdline.
if [ -x /recovery/bin/keycheck ]; then
    if /recovery/bin/keycheck || grep -q 'recovery' /proc/cmdline; then
        echo '[recovery] entering recovery mode'
        exec /bin/sh /recovery/start.sh
    fi
fi

"""
marker = "mkdir -p /dev/pts /dev/socket /android-root\n"
if 'entering recovery mode' in s:
    print('init already patched')
else:
    i = s.index(marker)
    s = s[:i] + block + s[i:]
    open(p,'w').write(s)
    print('init patched')
PY
grep -n "recovery" rd/init | head

echo "=== pack ramdisk ==="
cd rd
find . | fakeroot cpio -o -H newc --quiet | gzip -9 > ../new-ramdisk.gz
cd ..
ls -l unpacked/ramdisk new-ramdisk.gz

echo "=== repack boot.img ==="
python3 mkbootimg/mkbootimg.py \
  --header_version 2 \
  --kernel unpacked/kernel \
  --ramdisk new-ramdisk.gz \
  --dtb unpacked/dtb \
  --pagesize 0x00000800 \
  --base 0x00000000 \
  --kernel_offset 0x40080000 \
  --ramdisk_offset 0x42000000 \
  --second_offset 0x40f00000 \
  --tags_offset 0x40000100 \
  --dtb_offset 0x0000000044000000 \
  --board sun50i_arm64 \
  --cmdline 'selinux=1 enforcing=1 androidboot.selinux=enforcing' \
  -o boot-recovery.img
ls -l boot-recovery.img

echo "=== verify repack ==="
rm -rf verify
python3 mkbootimg/unpack_bootimg.py --boot_img boot-recovery.img --out verify --format=mkbootimg >/dev/null
sha256sum unpacked/kernel verify/kernel unpacked/dtb verify/dtb
file verify/ramdisk
gunzip -c verify/ramdisk | cpio -it --quiet | grep -E '^\./recovery/' | sort | head -30
