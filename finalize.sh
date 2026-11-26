#!/bin/bash
uname -a
head -2 /etc/os-release
id
df -h / | tail -1
echo "---tools---"
for c in python3 gcc aarch64-linux-gnu-gcc dtc cpio gzip git make xxd sgdisk fakeroot; do
  if command -v "$c" >/dev/null 2>&1; then echo "$c OK"; else echo "$c MISSING"; fi
done
echo "---net---"
timeout 15 curl -sI https://android.googlesource.com | head -3
echo "CURL_EXIT=$?"
