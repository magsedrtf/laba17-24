# Грязная база в чистую (3NF)

Исходник `dirty_orders.csv`: 10 000 заказов, всё в одной таблице на 12 колонок. Разложил её на 7 таблиц по 3NF и залил в SQLite (`shop.db`).

## Что было не так с исходником

- в одной ячейке лежало сразу несколько значений: `products_ordered`, `product_prices`, `product_categories` записаны через запятую и связаны только порядком. Это нарушает уже 1NF;
- данные клиента (имя, телефон, статус) повторялись в каждом его заказе, в среднем по 10 раз;
- цена и категория товара повторялись в каждом заказе, где он есть;
- скидка зависит от статуса (Bronze 0, Silver 5, Gold 10, Platinum 15), а не от клиента или заказа, то есть зависимость транзитивная: заказ → клиент → статус → скидка;
- имя менеджера дублировалось в каждой строке заказа;
- `customer_name` хранил имя и фамилию одной строкой, плюс у женщин фамилии не согласованы («Мария Иванов», «Ольга Смирнов»). Скрипт при переносе исправляет их на «Иванова», «Смирнова».

Ещё по ходу заметил (в базе это не исправлял, просто имейте в виду):
- один номер `+79995551458` записан у двух разных клиентов (user_704 и user_283), поэтому телефон не сделан UNIQUE;
- 4 разных менеджера с именем Анна (MNG-01, 03, 06, 09) и 2 Михаила. Это не ошибка, поэтому ключом остаётся `manager_id`, а не имя;
- около 400 заказов датированы позже сегодняшнего дня (до 2026-12-28). Проверяется запросом 5 в `queries.sql`.

## Как нормализовал

1NF: разбил списки товаров на строки. На каждый товар в заказе теперь отдельная запись в `order_items`, всего 19 964 позиции. Имя клиента разделено на `first_name` и `last_name`.

2NF: у `order_items` составной ключ `(order_id, product_id)`. Цена и категория зависят только от товара, а не от всего ключа, поэтому они переехали в `products`. Дата, клиент и менеджер зависят только от заказа, поэтому они в `orders`.

3NF: убрал транзитивные зависимости:
- клиент → статус → скидка: скидка в `statuses`;
- товар → категория: категории в отдельной таблице `categories`;
- заказ → менеджер → имя менеджера: имя в `managers`.

## Схема

```mermaid
erDiagram
    statuses   ||--o{ customers   : "статус"
    customers  ||--o{ orders      : "делает"
    managers   ||--o{ orders      : "ведёт"
    orders     ||--|{ order_items : "состоит из"
    products   ||--o{ order_items : "входит в"
    categories ||--o{ products    : "категория"

    statuses {
        int status_id PK
        text name
        int discount
    }
    customers {
        int customer_id PK
        text email
        text first_name
        text last_name
        text phone
        int status_id FK
    }
    managers {
        text manager_id PK
        text name
    }
    categories {
        int category_id PK
        text name
    }
    products {
        int product_id PK
        text name
        int price
        int category_id FK
    }
    orders {
        int order_id PK
        text order_date
        int customer_id FK
        text manager_id FK
    }
    order_items {
        int order_id PK
        int product_id PK
    }
```

Что получилось после переноса:

| таблица | строк |
|---|---|
| statuses | 4 |
| customers | 1000 |
| managers | 10 |
| categories | 3 |
| products | 9 |
| orders | 10000 |
| order_items | 19964 |

Нестыковок в самих данных скрипт не нашёл: у каждого товара всегда одна цена и категория, у статуса всегда одна скидка, у каждого `manager_id` одно имя.

## Файлы

- `dirty_orders.csv`: исходник;
- `schema.sql`: создание таблиц;
- `clean_db.py`: читает csv, чистит и заливает в `shop.db`;
- `shop.db`: готовая база;
- `queries.sql`: проверочные запросы (сборка исходной строки обратно через JOIN, сумма со скидкой, выручка менеджеров, топ товаров).

## Запуск

```bash
python clean_db.py
sqlite3 shop.db < queries.sql
```

Можно открыть `shop.db` в DB Browser for SQLite или в DBeaver и показать там схему.
