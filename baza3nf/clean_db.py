# Перегоняет грязную таблицу dirty_orders.csv в нормальную базу shop.db (3NF)
# запуск: python clean_db.py
import csv
import sqlite3
import os

SRC = "dirty_orders.csv"
DB = "shop.db"

FEMALE_NAMES = {"Анна", "Мария", "Ольга", "Елена"}


def split_list(s):
    # "Ноутбук, Кофемашина" -> ["Ноутбук", "Кофемашина"]
    return [x.strip() for x in s.split(",") if x.strip()]


def fix_surname(first, last):
    # в исходнике "Мария Иванов", "Ольга Смирнов" и т.д. - фамилии у женщин не склоняются
    # все фамилии в данных на -ов/-ев, так что просто добавляем "а"
    if first in FEMALE_NAMES and (last.endswith("ов") or last.endswith("ев")):
        return last + "а"
    return last


def main():
    if os.path.exists(DB):
        os.remove(DB)
    con = sqlite3.connect(DB)
    cur = con.cursor()
    with open("schema.sql", encoding="utf-8") as f:
        cur.executescript(f.read())

    statuses = {}    # имя -> id
    customers = {}   # email -> id
    managers = {}    # id -> имя
    categories = {}  # имя -> id
    products = {}    # имя -> (id, цена, категория)
    problems = []

    with open(SRC, encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    print("строк в исходнике:", len(rows))

    for r in rows:
        # --- статус + скидка ---
        st = r["customer_status"].strip()
        disc = int(r["customer_discount"])
        if st not in statuses:
            cur.execute("INSERT INTO statuses(name, discount) VALUES (?, ?)", (st, disc))
            statuses[st] = (cur.lastrowid, disc)
        elif statuses[st][1] != disc:
            problems.append(f"заказ {r['order_id']}: у статуса {st} другая скидка {disc}")

        # --- клиент ---
        email = r["customer_email"].strip().lower()
        if email not in customers:
            first, last = r["customer_name"].split(maxsplit=1)
            last = fix_surname(first, last)
            cur.execute(
                "INSERT INTO customers(email, first_name, last_name, phone, status_id) VALUES (?, ?, ?, ?, ?)",
                (email, first, last, r["customer_phone"].strip(), statuses[st][0]),
            )
            customers[email] = cur.lastrowid

        # --- менеджер ---
        mid = r["manager_id"].strip()
        mname = r["manager_name"].replace("Менеджер", "").strip()
        if mid not in managers:
            cur.execute("INSERT INTO managers(manager_id, name) VALUES (?, ?)", (mid, mname))
            managers[mid] = mname
        elif managers[mid] != mname:
            problems.append(f"заказ {r['order_id']}: у {mid} другое имя {mname}")

        # --- заказ ---
        cur.execute(
            "INSERT INTO orders(order_id, order_date, customer_id, manager_id) VALUES (?, ?, ?, ?)",
            (int(r["order_id"]), r["order_date"].strip(), customers[email], mid),
        )

        # --- товары (тут главная грязь: три списка через запятую в одной ячейке) ---
        names = split_list(r["products_ordered"])
        prices = split_list(r["product_prices"])
        cats = split_list(r["product_categories"])
        if not (len(names) == len(prices) == len(cats)):
            problems.append(f"заказ {r['order_id']}: не совпадает число товаров/цен/категорий")
            continue

        for name, price, cat in zip(names, prices, cats):
            price = int(price)
            if cat not in categories:
                cur.execute("INSERT INTO categories(name) VALUES (?)", (cat,))
                categories[cat] = cur.lastrowid
            if name not in products:
                cur.execute(
                    "INSERT INTO products(name, price, category_id) VALUES (?, ?, ?)",
                    (name, price, categories[cat]),
                )
                products[name] = (cur.lastrowid, price, cat)
            elif products[name][1:] != (price, cat):
                problems.append(f"заказ {r['order_id']}: у товара {name} другая цена/категория")
            cur.execute(
                "INSERT OR IGNORE INTO order_items(order_id, product_id) VALUES (?, ?)",
                (int(r["order_id"]), products[name][0]),
            )

    con.commit()

    print("\nчто получилось:")
    for t in ["statuses", "customers", "managers", "categories", "products", "orders", "order_items"]:
        n = cur.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
        print(f"  {t:12} {n}")

    print("\nнестыковок в данных:", len(problems))
    for p in problems[:20]:
        print("  ", p)

    con.close()
    print("\nготово ->", DB)


if __name__ == "__main__":
    main()
