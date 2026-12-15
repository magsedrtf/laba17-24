# свой клиент для чтения из виртуального устройства (доп. пункт из шага 3)
# запуск: python3 sensor_reader.py /dev/pts/1
import os
import sys

if len(sys.argv) < 2:
    print("укажи путь к устройству, например: python3 sensor_reader.py /dev/pts/1")
    sys.exit(1)

path = sys.argv[1]
fd = os.open(path, os.O_RDONLY | os.O_NOCTTY)  # O_NOCTTY чтобы pts не стал нашим управляющим терминалом
print(f"открыл {path}, fd = {fd}")

try:
    while True:
        data = os.read(fd, 64)
        if not data:
            print("read вернул 0 байт -> EOF, устройство закрыто")
            break
        print("получено:", data.decode(errors="replace").strip())
except OSError as e:
    print("ошибка чтения:", e)   # если ядро вернёт EIO, будет тут
except KeyboardInterrupt:
    pass
finally:
    os.close(fd)
