#!/bin/bash
cd ~/rec
echo "=== IKCONFIG probe ==="
for m in gzip xz; do :; done
# try extract-ikconfig if present
python3 - <<'PY'
import zlib,sys
data=open('/root/rec/unpacked/kernel','rb').read()
for magic,name in [(b'\x1f\x8b\x08','gzip')]:
    idx=data.find(magic)
    print('first gzip magic offset', idx)
    while idx!=-1:
        try:
            d=zlib.decompressobj(16+zlib.MAX_WBITS)
            out=d.decompress(data[idx:])
            if b'CONFIG_' in out[:200000]:
                print('IKCONFIG found at',idx,'len',len(out))
                open('/root/rec/kernel.config','wb').write(out)
                break
        except Exception as e:
            pass
        idx=data.find(magic,idx+1)
PY
if [ -f kernel.config ]; then
  grep -E '^CONFIG_(USB_HID|HID_GENERIC|HID_LOGITECH|INPUT_EVDEV|USB_EHCI|USB_OHCI|USB_SUNXI|FB_SUNXI|USB_MASS|USB_G_|ANDROID_USB|USB_CONFIGFS|USB_F_HID)' kernel.config || true
else
  echo "no embedded config"
  strings -n 8 unpacked/kernel | grep -E 'CONFIG_(USB_HID|HID_GENERIC|INPUT_EVDEV|FB_SUNXI)=' | head
fi
echo "=== kernel version strings ==="
strings -n 6 unpacked/kernel | grep -E '^Linux version ' | head -2
echo "=== dtb lcd bpp hints ==="
strings -n 6 unpacked/dtb | grep -Ei 'fb0|disp|rotation|lcd' | head -20
