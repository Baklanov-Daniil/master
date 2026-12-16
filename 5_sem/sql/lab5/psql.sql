cd "C:\Program Files\PostgreSQL\18\bin"
psql -U postgres -d sql_lab05_baklanov

CALL legacy.sync_from_source();
\watch 5

INSERT INTO customers (customer_id, full_name, email, phone, city, registration_date, loyalty_level)
VALUES
(1200, 'Тестовый Омский', 'test@omsk.ru', 79001234567, 'Омск', '2026-12-17', 'Базовый'),
(1201, 'Тестовый Московский', 'test@msk.ru', 79001234568, 'Москва', '2026-12-17', 'Базовый');

INSERT INTO orders (order_id, customer_id, order_date, product_category, quantity, unit_price, discount_percent, status)
VALUES
(60001, 1200, '2026-12-17', 'Книги', 2, 500.00, 10, 'Доставлен'),
(60002, 1201, '2026-12-17', 'Книги', 1, 300.00, 0, 'Доставлен');

-- В legacy должны появиться ВСЕ 4 новые строки (и омский, и московский)
SELECT * FROM legacy.customers WHERE customer_id IN (1200, 1201);
SELECT * FROM legacy.orders WHERE order_id IN (60001, 60002);

-- В migrated должен появиться ТОЛЬКО омский клиент и его заказ
SELECT * FROM migrated.customers WHERE customer_id IN (1200, 1201);
SELECT * FROM migrated.orders WHERE order_id IN (60001, 60002);