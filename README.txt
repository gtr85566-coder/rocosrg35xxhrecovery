#include <linux/input.h>
#include <sys/ioctl.h>
#include <fcntl.h>
#include <stdio.h>
#include <unistd.h>

#define BIT(a, n) ((a)[(n) / 8] & (1 << ((n) % 8)))

int main(void)
{
    char path[32];
    int i;

    for (i = 0; i < 40; i++) {
        int pad = 0;
        int partial = 0;
        int d;
        for (d = 0; d < 16; d++) {
            unsigned char cap[KEY_MAX / 8 + 1];
            unsigned char cur[KEY_MAX / 8 + 1];
            snprintf(path, sizeof(path), "/dev/input/event%d", d);
            int fd = open(path, O_RDONLY);
            if (fd < 0) continue;
            if (ioctl(fd, EVIOCGBIT(EV_KEY, sizeof(cap)), cap) < 0) {
                close(fd);
                continue;
            }
            if (ioctl(fd, EVIOCGKEY(sizeof(cur)), cur) < 0) {
                close(fd);
                continue;
            }
            /* Physical L1=BTN_WEST, R1=BTN_Z on RG35XX-H. */
            if (BIT(cap, BTN_WEST) && BIT(cap, BTN_Z)) {
                pad = 1;
                if (BIT(cur, BTN_WEST) && BIT(cur, BTN_Z)) {
                    close(fd);
                    return 0;
                }
                if (BIT(cur, BTN_WEST) || BIT(cur, BTN_Z)) partial = 1;
            }
            /* Alternative: Select+Start = BTN_TL+BTN_TR. */
            if (BIT(cap, BTN_TL) && BIT(cap, BTN_TR)) {
                pad = 1;
                if (BIT(cur, BTN_TL) && BIT(cur, BTN_TR)) {
                    close(fd);
                    return 0;
                }
                if (BIT(cur, BTN_TL) || BIT(cur, BTN_TR)) partial = 1;
            }
            close(fd);
        }
        if (pad && !partial) return 1;
        usleep(100000);
    }
    return 1;
}
