# держит /dev/virtual_cooler открытым 30 секунд,
# в это время в другом окне пробуем sudo rmmod virtual_cooler
import time

f = open("/dev/virtual_cooler", "r")
print("файл открыт, fd =", f.fileno())
print("жду 30 сек, давай rmmod в соседнем окне")
time.sleep(30)
f.close()
print("закрыл")
