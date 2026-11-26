#!/bin/bash
gunzip -c /root/rec/verify/ramdisk | cpio -it --quiet | grep recovery
echo "--- tree ---"
ls -lR /root/rec/rd/recovery
echo "--- syntax ---"
for f in /root/rec/rd/recovery/*.sh; do
  if sh -n "$f"; then echo "OK $f"; else echo "FAIL $f"; fi
done
echo "--- warnings in build log ---"
grep -iE "warning|error" /tmp/build.log | head -20 || echo none
