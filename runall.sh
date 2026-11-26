#!/bin/bash
cd /root/rec/out || exit 1
echo "=== recovery-ui under qemu (5s) ==="
timeout 5 qemu-aarch64-static ./recovery-ui 2>&1 | head -20
echo "ui_rc=${PIPESTATUS[0]} (124=still running, expected without fb)"
echo "=== keycheck under qemu (10s) ==="
timeout 10 qemu-aarch64-static ./keycheck
echo "keycheck_rc=$? (1 expected: no combo / no input)"
