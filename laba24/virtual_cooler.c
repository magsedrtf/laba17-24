#include <linux/init.h>      // Макросы __init и __exit
#include <linux/module.h>    // Базовые заголовки для LKM
#include <linux/kernel.h>    // Функция printk()
#include <linux/fs.h>        // Структура file_operations и register_chrdev
#include <linux/uaccess.h>   // Функция copy_to_user()

#define DEVICE_NAME "virtual_cooler" // Имя драйвера в /proc/devices

MODULE_LICENSE("GPL");               // Обязательная лицензия (без неё ядро заблокирует ряд функций)
MODULE_AUTHOR("Tsybenov Maksim, 32P-24");
MODULE_DESCRIPTION("Virtual Character Device Driver for Lab 24");

static int major_number;             // Переменная для хранения выделенного Major-номера
static int read_count = 0;           // Счетчик обращений к устройству

// --- ОБРАБОТЧИКИ СИСТЕМНЫХ ВЫЗОВОВ (RING 0) ---

// 1. Вызывается, когда программа в Ring 3 делает open("/dev/virtual_cooler", ...)
static int dev_open(struct inode *inodep, struct file *filep) {
    printk(KERN_INFO "virtual_cooler: Устройство открыто пользовательским процессом!\n");
    return 0;
}

// 2. Вызывается, когда программа в Ring 3 делает read()
static ssize_t dev_read(struct file *filep, char __user *buffer, size_t len, loff_t *offset) {
    char message[128];   // было 64, с фамилией строка длиннее, увеличил
    int msg_len;
    int errors;

    // Если offset > 0, значит данные уже прочитаны (возвращаем 0 — признак конца файла EOF)
    if (*offset > 0) {
        return 0;
    }

    read_count++;
    // Формируем ответ виртуального датчика (имитация оборотов кулера)
    // своя формула и фамилия, чтобы было видно что модуль пересобран
    msg_len = snprintf(message, sizeof(message), "Tsybenov 32P-24 | COOLER_RPM: %d (Read #%d)\n",
                       2400 + (read_count * 24), read_count);

    // если программа дала буфер меньше чем наша строка, отдаём сколько влезет
    // (в шаблоне этого не было, без проверки copy_to_user залез бы за край буфера пользователя)
    if (msg_len > len)
        msg_len = len;

    // Безопасно копируем байты из памяти ядра (Ring 0) в буфер процесса (Ring 3)
    errors = copy_to_user(buffer, message, msg_len);
    if (errors != 0) {
        printk(KERN_ALERT "virtual_cooler: Ошибка передачи байт в Ring 3!\n");
        return -EFAULT;
    }

    *offset += msg_len; // Сдвигаем указатель чтения
    printk(KERN_INFO "virtual_cooler: Передано %d байт пользователю.\n", msg_len);
    return msg_len;
}

// 3. Вызывается, когда программа в Ring 3 делает close()
static int dev_release(struct inode *inodep, struct file *filep) {
    printk(KERN_INFO "virtual_cooler: Устройство закрыто.\n");
    return 0;
}

// Таблица привязки системных вызовов VFS к нашим функциям драйвера
static struct file_operations fops = {
    .owner = THIS_MODULE,   // без этого ядро не считает ссылки на модуль и rmmod
                            // выгрузит его даже при открытом файле (см. контрольный вопрос 3)
    .open = dev_open,
    .read = dev_read,
    .release = dev_release,
};

// --- ТОЧКА ВХОДА ПРИ ЗАГРУЗКЕ МОДУЛЯ (insmod) ---
static int __init cooler_init(void) {
    // Просим ядро выделить свободный Major-номер (передаем 0 первым аргументом)
    major_number = register_chrdev(0, DEVICE_NAME, &fops);
    if (major_number < 0) {
        printk(KERN_ALERT "virtual_cooler: Сбой регистрации символьного устройства!\n");
        return major_number;
    }
    printk(KERN_INFO "virtual_cooler: Модуль загружен в Ring 0! Выделен Major номер: %d\n", major_number);
    return 0;
}

// --- ТОЧКА ВЫХОДА ПРИ ВЫГРУЗКЕ МОДУЛЯ (rmmod) ---
static void __exit cooler_exit(void) {
    unregister_chrdev(major_number, DEVICE_NAME);
    printk(KERN_INFO "virtual_cooler: Модуль выгружен из ядра. Ресурсы освобождены.\n");
}

module_init(cooler_init);
module_exit(cooler_exit);
