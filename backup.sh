так, по порядку. сначала про твою «OTG2», потому что от неё зависит половина гайда.

Что в dts про порты
узел	что это	режим	VBUS
usbc0 (ehci0/ohci0, sunxi-udc)	порт с OTG и зарядкой, завязан на AXP2202	OTG, переключается ролью	через AXP (drivevbus) и GPIO PI16
usbc1 (ehci1/ohci1)	отдельный хост-порт	только хост, usb_host_init_state = 1	GPIO PE19
usbc2, usbc3	в dts включены, VBUS-GPIO не заданы	хост	вероятно, ни к чему не подключены

Какой из двух USB-C ты называешь «OTG2», я по dts не скажу, это определяется только распайкой. Для мыши подходит usbc1: он всегда в хосте, и в recovery ничего переключать не надо. На usbc0 придётся менять роль через sysfs (в BSP-ядрах Allwinner для этого есть файл otg_role, найди его через find /sys -name otg_role), и он делит питание с зарядкой. Есть ещё GPIO allen_usb2_vbus_en (PI7) в узле AXP, похоже на отдельный включатель 5 В, но я не уверен.

Проверка без сборки чего-либо. Загрузи обычный Android с твоим ядром, подключи мышь в нужный порт и выполни adb shell getevent -l. Если двигаешь мышь и идут события, то железо, VBUS и драйверы HID в ядре в порядке, и recovery с этим же ядром тоже будет работать. Если событий нет, дальше всё упирается в ядро (см. шаг 3).

На какой базе делать

Не на TWRP и не на AOSP recovery от H616. Причины:

готового TWRP для H700 нет, а порт тянет за собой fbdev-бэкенд, super-разделы и сборку AOSP-дерева;
BSP H616 сделан для приставок (TV): AOSP recovery рассчитан на пульт и ТВ-экран, а у тебя 640×480 и геймпад;
у тебя уже есть рабочий ramdisk с меню выбора модели. Раз он рисует на экране и читает кнопки, значит fb0 и ввод в ядре работают.

Моя база: ramdisk из ROC OS + статический busybox + интерфейс на LVGL (fbdev + evdev с курсором мыши). Recovery встраивается в существующий boot.img как ветка в /init. Отдельного раздела recovery не нужно, как и правок U-Boot.

Шаг 0. Подготовка Windows
В PowerShell от администратора: wsl --install -d Ubuntu-24.04, потом перезагрузка.
Работай внутри Linux-файловой системы (~/rec), а не в /mnt/c. Иначе потеряешь права, симлинки и device-nodes в ramdisk.
Пакеты:
bash
sudo apt update && sudo apt install -y build-essential gcc-aarch64-linux-gnu \
  device-tree-compiler cpio gzip git python3 fakeroot xxd wget gdisk
mkdir -p ~/rec && cd ~/rec
git clone https://android.googlesource.com/platform/system/tools/mkbootimg
git clone -b release/v8.3 https://github.com/lvgl/lvgl
git clone -b release/v8.3 https://github.com/lvgl/lv_drivers
wget https://busybox.net/downloads/busybox-1.36.1.tar.bz2 && tar xf busybox-1.36.1.tar.bz2
Скопируй образ карты и boot.img в ~/rec и сначала работай с копиями.
Шаг 1. Распаковка boot.img
bash
xxd -l 8 boot.img     # ожидаю "ANDROID!"
python3 mkbootimg/unpack_bootimg.py --boot_img boot.img --out unpacked --format=mkbootimg

Скрипт напечатает готовую строку mkbootimg (версия заголовка, --base, --pagesize, --cmdline, --dtb и т.д.), сохрани её целиком. Если магия не ANDROID!, значит у Allwinner свой контейнер (boot.fex/uImage), и мне нужен вывод xxd -l 64 boot.img, тогда способ упаковки изменится.

Родной ramdisk распакуй через fakeroot, чтобы не потерять права:

bash
mkdir rd && cd rd
fakeroot sh -c 'gzip -dc ../unpacked/ramdisk | cpio -idmv'   # если lz4: lz4 -dc

Посмотри rd/init: на каком языке он написан (скорее всего sh) и как показывает меню выбора модели. Нужно знать, где он уже монтирует /proc, /sys, /dev.

Шаг 2. Устройство (dtb) трогать не надо

Для recovery используй dtb из самого boot.img. Твой .dts это его декомпиляция. U-Boot у Allwinner правит dtb перед запуском: в узле sdmmc@04020000 стоит status = "disabled", и его включает именно U-Boot. Если собрать dtb заново из .dts (dtc -I dts -O dtb), можно потерять эти патчи. Менять dts нужно, только если ты что-то в нём правишь (например, чтобы включить usbc2).

Шаг 3. Проверка ядра на мышь, экран и gadget

С живого Android: adb shell, затем

sh
zcat /proc/config.gz | grep -E "USB_HID|HID_GENERIC|HID_LOGITECH|INPUT_EVDEV|USB_EHCI|USB_OHCI|USB_SUNXI|FB_SUNXI|USB_MASS|USB_G_|ANDROID_USB"
cat /sys/class/graphics/fb0/bits_per_pixel /sys/class/graphics/fb0/virtual_size
lsmod; ls /vendor/lib/modules 2>/dev/null

Нужны: USB_HID + HID_GENERIC + INPUT_EVDEV (встроенными или как модули, которые ты положишь в ramdisk и загрузишь insmod). Если мышь в Android работает (проверка выше), этот пункт уже закрыт. Если нужного нет, потребуется пересборка ядра из исходников BSP, и тогда мне нужна информация, откуда ROC OS брала ядро.

Шаг 4. Busybox
bash
cd busybox-1.36.1
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig
sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/; s/CONFIG_TC=y/# CONFIG_TC is not set/' .config
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc)
mkdir -p ../rd/recovery/bin && cp busybox ../rd/recovery/bin/

(Отключение CONFIG_TC нужно, иначе busybox 1.36 не собирается с новыми заголовками ядра.)

Шаг 5. Интерфейс на LVGL с курсором мыши

В lvgl/ скопируй lv_conf_template.h в lv_conf.h и включи #if 1; то же для lv_drv_conf.h в lv_drivers/. Включи USE_FBDEV 1, USE_EVDEV 1, FBDEV_PATH "/dev/fb0". В lv_conf.h поставь LV_COLOR_DEPTH равным bits_per_pixel из шага 3 (скорее всего 32) и LV_FONT_MONTSERRAT_20 1.

main.c: меню из кнопок, каждая запускает скрипт. Мышь передаётся первым аргументом:

c
#include "lvgl/lvgl.h"
#include "lv_drivers/display/fbdev.h"
#include "lv_drivers/indev/evdev.h"
#include <unistd.h>
#include <stdlib.h>

#define W 640
#define H 480

static void on_click(lv_event_t *e) { system((const char *)lv_event_get_user_data(e)); }

static void add_btn(lv_obj_t *p, const char *label, const char *cmd) {
    lv_obj_t *b = lv_btn_create(p);
    lv_obj_set_size(b, 360, 52);
    lv_obj_add_event_cb(b, on_click, LV_EVENT_CLICKED, (void *)cmd);
    lv_obj_t *l = lv_label_create(b);
    lv_label_set_text(l, label);
    lv_obj_center(l);
}

int main(int argc, char **argv) {
    lv_init();
    fbdev_init();
    static lv_disp_draw_buf_t db;
    static lv_color_t buf[W * 100];
    lv_disp_draw_buf_init(&db, buf, NULL, W * 100);
    static lv_disp_drv_t dd;
    lv_disp_drv_init(&dd);
    dd.draw_buf = &db; dd.flush_cb = fbdev_flush; dd.hor_res = W; dd.ver_res = H;
    lv_disp_drv_register(&dd);

    if (argc > 1) {
        evdev_init();
        evdev_set_file(argv[1]);
        static lv_indev_drv_t id;
        lv_indev_drv_init(&id);
        id.type = LV_INDEV_TYPE_POINTER; id.read_cb = evdev_read;
        lv_indev_t *mouse = lv_indev_drv_register(&id);
        lv_obj_t *cur = lv_obj_create(lv_layer_sys());
        lv_obj_set_size(cur, 12, 12);
        lv_obj_set_style_radius(cur, LV_RADIUS_CIRCLE, 0);
        lv_obj_clear_flag(cur, LV_OBJ_FLAG_CLICKABLE);
        lv_indev_set_cursor(mouse, cur);
    }

    lv_obj_t *col = lv_obj_create(lv_scr_act());
    lv_obj_set_size(col, W, H);
    lv_obj_set_flex_flow(col, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_flex_align(col, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER);
    add_btn(col, "Backup partitions -> TF2",  "/recovery/backup.sh");
    add_btn(col, "Restore from TF2",          "/recovery/restore.sh");
    add_btn(col, "Flash image from TF2",      "/recovery/flash.sh");
    add_btn(col, "USB mass storage (TF1)",    "/recovery/ums.sh");
    add_btn(col, "Reboot",                    "reboot -f");

    while (1) { lv_timer_handler(); usleep(5000); }
}

Примечания: в LVGL 8.3 драйвер evdev обрабатывает REL_X/REL_Y, но если курсор не двигается, смотри lv_drivers/indev/evdev.c. lv_obj_t * под курсор создавай на lv_layer_sys(), иначе его перекроют кнопки.

keycheck.c определяет, что при загрузке зажата комбинация (по умолчанию L1+R1, коды BTN_TL/BTN_TR; уточни свои через getevent -l в Android):

c
#include <linux/input.h>
#include <sys/ioctl.h>
#include <fcntl.h>
#include <stdio.h>
#include <unistd.h>
#define BIT(a, n) ((a)[(n) / 8] & (1 << ((n) % 8)))
int main(void) {
    char path[32]; unsigned char keys[KEY_MAX / 8 + 1];
    for (int i = 0; i < 16; i++) {
        snprintf(path, sizeof path, "/dev/input/event%d", i);
        int fd = open(path, O_RDONLY); if (fd < 0) continue;
        if (ioctl(fd, EVIOCGKEY(sizeof keys), keys) >= 0 &&
            BIT(keys, BTN_TL) && BIT(keys, BTN_TR)) return 0;
        close(fd);
    }
    return 1;
}

Makefile:

make
CC=aarch64-linux-gnu-gcc
CFLAGS=-O2 -I. -Ilvgl -Ilv_drivers
SRCS=main.c $(shell find lvgl/src -name '*.c') lv_drivers/display/fbdev.c lv_drivers/indev/evdev.c
all: recovery-ui keycheck
recovery-ui: $(SRCS:.c=.o)
	$(CC) -static -o $@ $^ -lm
keycheck: keycheck.c
	$(CC) -static -O2 -o $@ $<

После make положи recovery-ui и keycheck в rd/recovery/bin/.

Шаг 6. Скрипты и ветка в /init

rd/recovery/start.sh (ждёт мышь и запускает интерфейс):

sh
#!/recovery/bin/busybox sh
B=/recovery/bin
$B/busybox --install -s $B
export PATH=$B:$PATH
mount -t proc proc /proc 2>/dev/null; mount -t sysfs sys /sys 2>/dev/null
mount -t devtmpfs dev /dev 2>/dev/null
mkdir -p /mnt/tf1 /mnt/tf2 /tmp
# если мышь на usbc0: echo usb_host > $(find /sys -name otg_role | head -1)
mouse=""
for i in $(seq 1 20); do
  mouse=$(awk '/^H: Handlers=/ && /mouse/ {for(i=1;i<=NF;i++) if($i ~ /^event/) print "/dev/input/"$i}' /proc/bus/input/devices | head -1)
  [ -n "$mouse" ] && break
  sleep 1
done
while true; do $B/recovery-ui $mouse; done

backup.sh, restore.sh, flash.sh, ums.sh пишутся под твою таблицу разделов (см. ниже). Например, бэкап:

sh
mount /dev/mmcblk1p1 /mnt/tf2
dd if=/dev/mmcblk0 bs=4M count=<N> | gzip > /mnt/tf2/tf1-$(date +%F).img.gz

(какой mmcblkN это TF1, а какой TF2, сверь по cat /proc/partitions в Android).

Ветка в rd/init, после монтирования /proc, /dev и до switch_root:

sh
if /recovery/bin/keycheck || grep -q "recovery" /proc/cmdline; then
    exec /recovery/start.sh
fi

Дальше из этого можно сделать и режим по долгому нажатию из dts (key_boot_recovery, PH9, 2 с). Но не знаю, что U-Boot передаёт в cmdline в этом случае, это надо проверять на устройстве.

Шаг 7. Упаковка и запись
bash
cd rd && find . | fakeroot cpio -o -H newc | gzip -9 > ../new-ramdisk.gz && cd ..
# строку mkbootimg возьми из шага 1, замени --ramdisk
python3 mkbootimg/mkbootimg.py <параметры из unpack_bootimg> \
    --kernel unpacked/kernel --ramdisk new-ramdisk.gz -o boot-recovery.img

Запись в образ карты без монтирования (если раздел boot сырой):

bash
sgdisk -p card.img                       # найди start-сектор раздела boot
dd if=boot-recovery.img of=card.img bs=512 seek=<START> conv=notrunc

Размер нового boot.img не должен превышать раздел. Если boot это FAT-раздел с файлами, смонтируй: sudo losetup -fP --show card.img, затем mount /dev/loopXpY. Готовый card.img записывай на запасную карту через Rufus или Balena Etcher.

Порядок тестирования (по шагам)
Запасная карта, оригинальная остаётся нетронутой.
UART на ttyS0 (в bootargs console=ttyS0), без него отладка в слепую.
Сначала собери вариант, где в recovery только busybox sh на экране или UART, потом добавляй UI.
Потом мышь: в recovery выполни cat /proc/bus/input/devices и lsusb/ls /sys/bus/usb/devices.
Чего я не знаю и что надо проверить
формат boot.img и параметры заголовка (шаг 1);
есть ли в ядре HID и в какой форме (шаг 3);
глубину цвета fb0 и ориентацию панели (шаг 3);
что именно делает U-Boot по долгому нажатию PH9;
таблицу разделов образа.

Весь код выше написан без возможности собрать его здесь (нет сети и исходников), поэтому он не проверен компилятором. Если пришлёшь вывод unpack_bootimg, sgdisk -p card.img, содержимое rd/init и zcat /proc/config.gz | grep -E "USB|HID|FB", подгоню скрипты и заголовок под твой образ. Если нужно, оформлю гайд отдельным документом.