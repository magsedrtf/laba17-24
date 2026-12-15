-- проверочные запросы к shop.db
-- sqlite3 shop.db < queries.sql   (или открыть в DB Browser for SQLite)

.headers on
.mode column

-- 1. собрать обратно исходную "грязную" строку из нормальных таблиц (доказываем, что ничего не потеряли)
SELECT o.order_id, o.order_date, c.email, c.first_name || ' ' || c.last_name AS customer,
       s.name AS status, s.discount,
       GROUP_CONCAT(p.name, ', ') AS products,
       m.manager_id, m.name AS manager
FROM orders o
JOIN customers c  ON c.customer_id = o.customer_id
JOIN statuses s   ON s.status_id = c.status_id
JOIN managers m   ON m.manager_id = o.manager_id
JOIN order_items i ON i.order_id = o.order_id
JOIN products p   ON p.product_id = i.product_id
WHERE o.order_id BETWEEN 100001 AND 100005
GROUP BY o.order_id;

-- 2. сумма заказа со скидкой клиента
SELECT o.order_id, SUM(p.price) AS total, s.discount,
       ROUND(SUM(p.price) * (100 - s.discount) / 100.0) AS total_with_discount
FROM orders o
JOIN order_items i ON i.order_id = o.order_id
JOIN products p    ON p.product_id = i.product_id
JOIN customers c   ON c.customer_id = o.customer_id
JOIN statuses s    ON s.status_id = c.status_id
GROUP BY o.order_id
ORDER BY total_with_discount DESC
LIMIT 5;

-- 3. выручка по менеджерам
SELECT m.manager_id, m.name, COUNT(DISTINCT o.order_id) AS orders, SUM(p.price) AS revenue
FROM managers m
JOIN orders o      ON o.manager_id = m.manager_id
JOIN order_items i ON i.order_id = o.order_id
JOIN products p    ON p.product_id = i.product_id
GROUP BY m.manager_id
ORDER BY revenue DESC;

-- 4. какие товары берут чаще всего
SELECT p.name, cat.name AS category, COUNT(*) AS times_ordered
FROM order_items i
JOIN products p     ON p.product_id = i.product_id
JOIN categories cat ON cat.category_id = p.category_id
GROUP BY p.product_id
ORDER BY times_ordered DESC;

-- 5. заказы с датой позже сегодняшнего дня (в исходнике такие есть)
SELECT COUNT(*) AS future_orders FROM orders WHERE order_date > DATE('now');
