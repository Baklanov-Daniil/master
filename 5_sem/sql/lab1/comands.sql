-- Временная таблица для клиентов
CREATE TABLE IF NOT EXISTS customers_staging (
    customer_id TEXT,
    full_name TEXT,
    email TEXT,
    phone TEXT,
    city TEXT,
    registration_date TEXT,
    loyalty_level TEXT
);

-- Временная таблица для заказов
CREATE TABLE IF NOT EXISTS orders_staging (
    order_id TEXT,
    customer_id TEXT,
    order_date TEXT,
    product_category TEXT,
    quantity TEXT,
    unit_price TEXT,
    discount_percent TEXT,
    status TEXT
);

-- Основные таблицы
CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    full_name VARCHAR(200) NOT NULL,
    email VARCHAR(100),
    phone BIGINT,
    city VARCHAR(100),
    registration_date DATE,
    loyalty_level VARCHAR(50)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    order_date DATE,
    product_category VARCHAR(100),
    quantity INTEGER,
    unit_price NUMERIC(12,2),
    discount_percent NUMERIC(5,2),
    status VARCHAR(50)
);

TRUNCATE TABLE customers;

INSERT INTO customers (
    customer_id, full_name, email, phone, city, registration_date, loyalty_level
)
SELECT 
    customer_id::INTEGER,
    
    -- full_name: убираем кавычки и концевые запятые
    TRIM(BOTH ',' FROM TRIM(BOTH '"' FROM TRIM(full_name))),
    
    -- email: убираем точку с запятой в конце
    TRIM(BOTH ';' FROM TRIM(email)),
    
    -- phone: оставляем только цифры и преобразуем в BIGINT
    NULLIF(regexp_replace(phone, '[^0-9]', '', 'g'), '')::BIGINT,
    
    -- city: убираем скобки и текст 'NULL'
    NULLIF(TRIM(BOTH ')' FROM TRIM(BOTH '(' FROM TRIM(city))), 'NULL'),
    
    -- registration_date: 1900-01-01 → NULL, 20.03.2025 → корректный формат
    CASE 
        WHEN TRIM(registration_date) = '1900-01-01' THEN NULL
        WHEN TRIM(registration_date) LIKE '__.__.____' THEN TO_DATE(TRIM(registration_date), 'DD.MM.YYYY')
        ELSE NULLIF(TRIM(registration_date), '')::DATE
    END,
    
    -- loyalty_level: заменяем тире '—' на NULL
    NULLIF(TRIM(loyalty_level), '—')

FROM customers_staging
WHERE customer_id IS NOT NULL AND TRIM(customer_id) != '';

-- Удаляем все строки, где order_id не является числом (включая заголовочную строку)
DELETE FROM orders_staging 
WHERE order_id !~ '^\d+$';
-- Очищаем основную таблицу
TRUNCATE TABLE orders;

-- Снимаем ограничение NOT NULL с customer_id (чтобы можно было вставить NULL для отсутствующих клиентов)
ALTER TABLE orders ALTER COLUMN customer_id DROP NOT NULL;

-- Переносим и чистим данные
INSERT INTO orders (
    order_id, customer_id, order_date, product_category, 
    quantity, unit_price, discount_percent, status
)
SELECT 
    order_id::INTEGER,
    
    -- customer_id: если ID нет в customers — ставим NULL
    CASE 
        WHEN customer_id::INTEGER IN (SELECT customer_id FROM customers) 
        THEN customer_id::INTEGER 
        ELSE NULL 
    END,
    
    -- Даты: разные форматы (13.09.2024, 2024/08/02, 2024-12-08)
    CASE 
        WHEN TRIM(order_date) LIKE '__.__.____' THEN TO_DATE(TRIM(order_date), 'DD.MM.YYYY')
        WHEN TRIM(order_date) LIKE '____/__/__' THEN TO_DATE(TRIM(order_date), 'YYYY/MM/DD')
        ELSE NULLIF(TRIM(order_date), '')::DATE
    END,
    
    -- Категория: убираем кавычки, точки с запятой, пробелы, приводим к нормальному виду
    INITCAP(TRIM(BOTH '"' FROM TRIM(BOTH ';' FROM TRIM(product_category)))),
    
    -- Количество: преобразуем в INTEGER
    NULLIF(TRIM(quantity), '')::INTEGER,
    
    -- Цена: убираем все пробелы (в т.ч. неразрывные), меняем запятую на точку, заменяем текст 'NULL'
    NULLIF(REPLACE(regexp_replace(unit_price, '\s+', '', 'g'), ',', '.'), 'NULL')::NUMERIC(12,2),
    
    -- Скидка: меняем запятую на точку
    NULLIF(REPLACE(discount_percent, ',', '.'), '')::NUMERIC(5,2),
    
    -- Статус: убираем точки, скобки, пробелы, приводим к заглавной первой букве
    INITCAP(TRIM(BOTH ')' FROM TRIM(BOTH '(' FROM TRIM(BOTH '.' FROM TRIM(status)))))
    
FROM orders_staging
WHERE order_id IS NOT NULL AND TRIM(order_id) != '';