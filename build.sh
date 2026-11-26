#!/bin/bash
for f in /root/rec/boot.img /root/rec/boot-recovery.img; do
  echo "=== $f ==="
  grep -abo 'AVB0\|AVBf\|avbtool' "$f" | head || true
  echo "--- tail ---"
  tail -c 96 "$f" | xxd
  stat -c '%s bytes' "$f"
done
