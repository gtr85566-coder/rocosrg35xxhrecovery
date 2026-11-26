#!/bin/bash
cd /root/rec || exit 1
python3 - <<'PY'
p='boot-recovery.img'
f=open(p,'r+b')
f.seek(28)
f.write((0x40f00000).to_bytes(4,'little'))
f.close()
print('patched second_addr at offset 28')
PY
python3 mkbootimg/unpack_bootimg.py --boot_img boot-recovery.img --out /tmp/u_new2 --format=mkbootimg > /tmp/params_new2.txt
cat /tmp/params_new2.txt
diff <(sed 's#/tmp/u_orig#X#g' /tmp/params_orig.txt) <(sed 's#/tmp/u_new2#X#g' /tmp/params_new2.txt) && echo PARAMS_MATCH_ORIGINAL
xxd -l 48 boot-recovery.img
cp -f boot-recovery.img /mnt/d/systema/Desktop/recovery/boot-recovery.img
sha256sum boot-recovery.img
