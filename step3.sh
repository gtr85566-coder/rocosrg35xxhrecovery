#!/bin/bash
set -e
cd ~/rec
rm -rf rd
mkdir rd
cd rd
fakeroot sh -c 'gzip -dc ../unpacked/ramdisk | cpio -idm --quiet'
echo "=== top level ==="
ls -la
echo "=== init ==="
head -100 init
echo "=== find recovery-ish ==="
find . -maxdepth 2 | sort | head -80
