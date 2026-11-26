#!/bin/bash
bash /mnt/c/Users/ivan/AppData/Local/Temp/opencode/build.sh > /tmp/build.log 2>&1
rc=$?
echo "RC=$rc"
tail -60 /tmp/build.log
