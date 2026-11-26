#!/bin/bash
cd /root/rec
python3 mkbootimg/unpack_bootimg.py --boot_img boot.img --out /tmp/u_orig --format=mkbootimg > /tmp/params_orig.txt
python3 mkbootimg/unpack_bootimg.py --boot_img boot-recovery.img --out /tmp/u_new --format=mkbootimg > /tmp/params_new.txt
echo "--- original params ---"; cat /tmp/params_orig.txt
echo "--- new params ---"; cat /tmp/params_new.txt
echo "--- diff (expected only none) ---"
diff <(sed 's#/tmp/u_orig#X#g' /tmp/params_orig.txt) <(sed 's#/tmp/u_new#X#g' /tmp/params_new.txt) && echo IDENTICAL_PARAMS
echo "--- header hexdump first 64 bytes ---"
xxd -l 64 boot.img
xxd -l 64 boot-recovery.img
cp -f boot-recovery.img /mnt/d/systema/Desktop/recovery/boot-recovery.img
cp -f new-ramdisk.gz /mnt/d/systema/Desktop/recovery/recovery-ramdisk.gz
ls -l /mnt/d/systema/Desktop/recovery/
sha256sum boot-recovery.img new-ramdisk.gz
