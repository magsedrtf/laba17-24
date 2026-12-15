import os
import pty
import time
import random

print("[ЯДРО LINUX] Вызываем системную функцию openpty() для создания пары PTY...")
# Создаем пару: master_fd (дескриптор управления) и slave_fd (дескриптор устройства)
master_fd, slave_fd = pty.openpty()

# Получаем системное имя созданного файла символьного устройства в /dev/pts/
slave_device_path = os.ttyname(slave_fd)

print(f"[УСПЕХ] Виртуальное символьное устройство зарегистрировано в VFS!")
print(f"[ПУТЬ К УСТРОЙСТВУ] {slave_device_path}")
print(f"[ДЕСКРИПТОРЫ] Master FD = {master_fd}, Slave FD = {slave_fd}")
print("\n[ЭМУЛЯТОР] Устройство готово к работе. Запустите программу-клиент для чтения!")
print("Для остановки нажмите Ctrl+C.\n")

try:
    packet_num = 1
    while True:
        # Формируем условный пакет данных с датчика (например, температура и обороты)
        rpm = random.randint(1150, 1450)
        temp = round(random.uniform(38.0, 45.5), 1)
        
        # Обязательно добавляем символ переноса строки (\n), так как терминалы буферизуют ввод построчно
        raw_payload = f"PKT:{packet_num:03d}|FAN_RPM:{rpm}|TEMP:{temp}C\n".encode('utf-8')
        
        # Пишем сырые байты напрямую в Master-дескриптор ядра
        os.write(master_fd, raw_payload)
        print(f"[ОТПРАВЛЕНО В ШИНУ] -> {raw_payload.decode('utf-8').strip()}")
        
        packet_num += 1
        time.sleep(1)

except KeyboardInterrupt:
    print("\n[СИСТЕМА] Получен сигнал прерывания. Закрываем дескрипторы устройства...")
finally:
    # При закрытии дескрипторов ядро автоматически удалит файл из /dev/pts/
    os.close(master_fd)
    os.close(slave_fd)
    print(f"[СИСТЕМА] Устройство {slave_device_path} удалено из ядра.")
