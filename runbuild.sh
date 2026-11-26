#!/bin/bash
bash /mnt/c/Users/ivan/AppData/Local/Temp/opencode/build.sh > /tmp/build.log 2>&1 || { echo BUILD_FAILED; tail -40 /tmp/build.log; exit 1; }
echo BUILD_OK
bash /mnt/c/Users/ivan/AppData/Local/Temp/opencode/finalize.sh > /tmp/finalize.log 2>&1 || { echo FINALIZE_FAILED; tail -20 /tmp/finalize.log; exit 1; }
bash /mnt/c/Users/ivan/AppData/Local/Temp/opencode/patchhdr.sh > /tmp/patch.log 2>&1
tail -20 /tmp/patch.log
echo "=== ramdisk recovery files ==="
gunzip -c /root/rec/verify/ramdisk | cpio -it --quiet | grep recovery
echo "=== final desktop files ==="
ls -l /mnt/d/systema/Desktop/recovery/
sha256sum /mnt/d/systema/Desktop/recovery/boot-recovery.img /mnt/d/systema/Desktop/recovery/recovery-ramdisk.gz
