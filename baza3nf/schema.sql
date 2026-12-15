-- Нормализованная база (3NF) для dirty_orders.csv
-- писал под SQLite, но в PostgreSQL тоже зайдёт почти без правок
-- (AUTOINCREMENT убрать, INTEGER PRIMARY KEY заменить на SERIAL)

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS statuses;
DROP TABLE IF EXISTS managers;

-- статус клиента и скидка. скидка зависит от статуса, а не от клиента,
-- поэтому вынесена сюда (иначе транзитивная зависимость, нарушение 3NF)
CREATE TABLE statuses (
    status_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT NOT NULL UNIQUE,
    discount    INTEGER NOT NULL CHECK (discount BETWEEN 0 AND 100)
);

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY AUTOINCREMENT,
    email       TEXT NOT NULL UNIQUE,
    first_name  TEXT NOT NULL,
    last_name   TEXT NOT NULL,
    phone       TEXT NOT NULL,          -- не UNIQUE: в данных один номер у двух клиентов
    status_id   INTEGER NOT NULL REFERENCES statuses(status_id)
);

CREATE TABLE managers (
    manager_id  TEXT PRIMARY KEY,       -- MNG-01 ... MNG-10, оставил как в исходнике
    name        TEXT NOT NULL           -- имена повторяются (4 разных Анны), это нормально
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT NOT NULL UNIQUE,
    price       INTEGER NOT NULL CHECK (price > 0),
    category_id INTEGER NOT NULL REFERENCES categories(category_id)
);

CREATE TABLE orders (
    order_id    INTEGER PRIMARY KEY,    -- номер заказа из исходника
    order_date  TEXT NOT NULL,          -- ISO формат ГГГГ-ММ-ДД
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    manager_id  TEXT NOT NULL REFERENCES managers(manager_id)
);

-- связь многие-ко-многим заказ <-> товар
CREATE TABLE order_items (
    order_id    INTEGER NOT NULL REFERENCES orders(order_id),
    product_id  INTEGER NOT NULL REFERENCES products(product_id),
    PRIMARY KEY (order_id, product_id)
);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_manager  ON orders(manager_id);
CREATE INDEX idx_items_product   ON order_items(product_id);
