CREATE DATABASE sql_lab5;

CREATE EXTENSION IF NOT EXISTS postgres_fdw;
CREATE SCHEMA legacy;
CREATE SCHEMA migrated;

CREATE TABLE legacy.customers (
    customer_id       INTEGER PRIMARY KEY,
    full_name         VARCHAR(200) NOT NULL,
    email             VARCHAR(100),
    phone             BIGINT,
    city              VARCHAR(100),
    registration_date DATE,
    loyalty_level     VARCHAR(50)
);

CREATE TABLE legacy.orders (
    order_id          INTEGER PRIMARY KEY,
    customer_id       INTEGER NOT NULL,
    order_date        DATE,
    product_category  VARCHAR(100),
    quantity          INTEGER,
    unit_price        NUMERIC(12,2),
    discount_percent  NUMERIC(5,2),
    status            VARCHAR(50)
);

-- Справочник городов
CREATE TABLE migrated.cities (
    city_id SERIAL PRIMARY KEY,
    code    VARCHAR(50) UNIQUE NOT NULL,
    name    VARCHAR(100) NOT NULL
);

CREATE TABLE migrated.customers (
    customer_id       INTEGER PRIMARY KEY,
    full_name         VARCHAR(200) NOT NULL,
    email             VARCHAR(100),
    phone             BIGINT,
    city_id           INTEGER NOT NULL REFERENCES migrated.cities(city_id),
    registration_date DATE,
    loyalty_level     VARCHAR(50)
);

CREATE TABLE migrated.orders (
    order_id          INTEGER PRIMARY KEY,
    customer_id       INTEGER NOT NULL REFERENCES migrated.customers(customer_id),
    order_date        DATE,
    product_category  VARCHAR(100),
    quantity          INTEGER,
    unit_price        NUMERIC(12,2),
    discount_percent  NUMERIC(5,2),
    status            VARCHAR(50)
);

CREATE SERVER migration_source
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (host '127.0.0.1', port '5432', dbname 'sql_lab1');

CREATE USER MAPPING FOR CURRENT_USER
SERVER migration_source
OPTIONS (user 'postgres', password '12345');

CREATE FOREIGN TABLE legacy.source_customers (
    customer_id       INTEGER,
    full_name         VARCHAR(200),
    email             VARCHAR(100),
    phone             BIGINT,
    city              VARCHAR(100),
    registration_date DATE,
    loyalty_level     VARCHAR(50)
) SERVER migration_source
OPTIONS (schema_name 'public', table_name 'customers');

CREATE FOREIGN TABLE legacy.source_orders (
    order_id          INTEGER,
    customer_id       INTEGER,
    order_date        DATE,
    product_category  VARCHAR(100),
    quantity          INTEGER,
    unit_price        NUMERIC(12,2),
    discount_percent  NUMERIC(5,2),
    status            VARCHAR(50)
) SERVER migration_source
OPTIONS (schema_name 'public', table_name 'orders');

CREATE OR REPLACE FUNCTION migrated.process_customer()
RETURNS trigger AS $$
BEGIN
    IF NEW.city = 'Омск' THEN
        INSERT INTO migrated.cities (code, name)
        VALUES ('omsk', 'Омск')
        ON CONFLICT (code) DO NOTHING;

        INSERT INTO migrated.customers (
            customer_id, full_name, email, phone, city_id,
            registration_date, loyalty_level
        )
        SELECT
            NEW.customer_id,
            NEW.full_name,
            NEW.email,
            NEW.phone,
            c.city_id,
            NEW.registration_date,
            NEW.loyalty_level
        FROM migrated.cities c
        WHERE c.code = 'omsk'
        ON CONFLICT (customer_id) DO NOTHING;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER customers_to_migrated
AFTER INSERT ON legacy.customers
FOR EACH ROW
EXECUTE FUNCTION migrated.process_customer();

CREATE OR REPLACE FUNCTION migrated.process_order()
RETURNS trigger AS $$
DECLARE
    v_city VARCHAR(100);
BEGIN
    SELECT city INTO v_city
    FROM legacy.customers
    WHERE customer_id = NEW.customer_id;

    IF v_city = 'Омск' THEN
        INSERT INTO migrated.cities (code, name)
        VALUES ('omsk', 'Омск')
        ON CONFLICT (code) DO NOTHING;

        INSERT INTO migrated.customers (
            customer_id, full_name, email, phone, city_id,
            registration_date, loyalty_level
        )
        SELECT
            c.customer_id, c.full_name, c.email, c.phone,
            ct.city_id, c.registration_date, c.loyalty_level
        FROM legacy.customers c
        JOIN migrated.cities ct ON ct.code = 'omsk'
        WHERE c.customer_id = NEW.customer_id
        ON CONFLICT (customer_id) DO NOTHING;

        INSERT INTO migrated.orders (
            order_id, customer_id, order_date, product_category,
            quantity, unit_price, discount_percent, status
        ) VALUES (
            NEW.order_id, 
            NEW.customer_id, 
            NEW.order_date,
            NEW.product_category, 
            NEW.quantity, 
            NEW.unit_price,
            NEW.discount_percent, 
            NEW.status
        )
        ON CONFLICT (order_id) DO NOTHING;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER orders_to_migrated
AFTER INSERT ON legacy.orders
FOR EACH ROW
EXECUTE FUNCTION migrated.process_order();

CREATE OR REPLACE PROCEDURE legacy.sync_from_source()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO legacy.customers (
        customer_id, full_name, email, phone, city,
        registration_date, loyalty_level
    )
    SELECT
        customer_id, full_name, email, phone, city,
        registration_date, loyalty_level
    FROM legacy.source_customers
    ON CONFLICT (customer_id) DO NOTHING;

    INSERT INTO legacy.orders (
        order_id, customer_id, order_date, product_category,
        quantity, unit_price, discount_percent, status
    )
    SELECT
        order_id, customer_id, order_date, product_category,
        quantity, unit_price, discount_percent, status
    FROM legacy.source_orders
    ON CONFLICT (order_id) DO NOTHING;
END;
$$;

CALL legacy.sync_from_source();

-- 1 город (Омск)
SELECT * FROM migrated.cities;

-- 5 клиентов из Омска
SELECT COUNT(*) FROM migrated.customers;
SELECT customer_id, full_name FROM migrated.customers ORDER BY customer_id;

-- 18 заказов
SELECT COUNT(*) FROM migrated.orders;
