anbernic rg35xxh recovery project
Working on rocos 0.0.4 rn
ROC OS Recovery for Anbernic RG35XX-H (Allwinner H700)
=====================================================

What is it
Custom recovery based on initramfs, built into boot.img (there is no separate recovery partition in GPT). Inside: stock kernel 4.9.170, stock busybox from ramdisk, static aarch64 binaries, and UI on LVGL 8.3 (fbdev + evdev).

Boot chain: BootROM -> boot0 -> U-Boot (logo) -> boot.img
(kernel + ramdisk) -> Android or recovery (decided by /init via buttons).

Entering recovery: hold L1+R1 during cold boot, or pass the word “recovery” in the kernel cmdline.

IMPORTANT: `adb reboot recovery` does not work. U-Boot, for this reason, looks for a non‑existent recovery partition and gets stuck on the logo forever. Our /init doesn’t reach this point. This is not a recovery bug.



Zip contents
--------------
src/ main.c (UI), keycheck.c, reboot2.c, lv_conf.h, lv_drv_conf.h
scripts/ runtime scripts, placed in /recovery inside the ramdisk:
 start.sh, lib.sh, backup.sh, r
