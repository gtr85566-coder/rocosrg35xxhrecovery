#!/bin/bash
cd ~/rec/rd
echo "=== busybox ==="
file bin/busybox; ls -l bin/busybox bin/sh bin/ls
echo "=== init tail ==="
sed -n '100,220p' init
echo "=== grow ==="
ls -la grow
