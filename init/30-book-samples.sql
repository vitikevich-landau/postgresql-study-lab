-- Учебные данные для PostgreSQL 18.
\set ON_ERROR_STOP on

-- Максим Чалышев, «PostgreSQL. Сто шагов от новичка до профессионала» (2026).
CREATE DATABASE flower_delivery;
\connect flower_delivery
BEGIN;

-- https://github.com/atvcross/posgreesqlbook/blob/411ab55216f0edc01b3d9feefb01c8eb95ff09ab/script_flowers.sql
-- =============================================
-- Учебная схема: Доставка цветов (PostgreSQL)
-- Для книги «PostgreSQL от новичка до профессионала»
-- Версия с датами рождения, NULL-значениями,
-- городами без клиентов и статусами заказов
-- =============================================

-- =============================================
-- Удаление таблиц (если существуют)
-- =============================================
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS clients;
DROP TABLE IF EXISTS cities;
DROP TABLE IF EXISTS colors;
DROP TABLE IF EXISTS flowers;

-- =============================================
-- Создание таблиц
-- =============================================

-- Таблица цветов
CREATE TABLE flowers (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    price NUMERIC(10,2) NOT NULL CHECK (price > 0)
);

-- Таблица оттенков (ключ — двухбуквенный код)
CREATE TABLE colors (
    code CHAR(2) PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

-- Таблица городов (население может быть NULL)
CREATE TABLE cities (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    population INTEGER CHECK (population > 0)
);

-- Таблица клиентов (телефон — 9 цифр, без первой)
CREATE TABLE clients (
    phone TEXT PRIMARY KEY CHECK (phone ~ '^[0-9]{9}$'),
    name TEXT NOT NULL,
    city_id INTEGER NOT NULL,
    birth_date DATE
);

-- Таблица заказов (без внешних ключей, но со статусом)
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    client_phone TEXT NOT NULL,
    flower_id INTEGER NOT NULL,
    color_code CHAR(2) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    order_ts TIMESTAMP NOT NULL,
    status TEXT NOT NULL DEFAULT 'новый' CHECK (status IN ('новый', 'в доставке', 'доставлен', 'отменён'))
);

-- =============================================
-- Наполнение данными
-- =============================================

-- Цветы
INSERT INTO flowers (name, price) VALUES
    ('Роза', 150),
    ('Тюльпан', 90),
    ('Хризантема', 110),
    ('Лилия', 130),
    ('Пион', 200),
    ('Гербера', 80),
    ('Орхидея', 250),
    ('Ромашка', 60);

-- Оттенки
INSERT INTO colors (code, name) VALUES
    ('re', 'красный'),
    ('wh', 'белый'),
    ('pi', 'розовый'),
    ('ye', 'жёлтый'),
    ('pu', 'фиолетовый'),
    ('or', 'оранжевый'),
    ('bo', 'бордовый'),
    ('li', 'сиреневый');

-- Города (часть с NULL-населением)
INSERT INTO cities (name, population) VALUES
    ('Москва', 13000000),
    ('Санкт-Петербург', 5600000),
    ('Казань', 1300000),
    ('Новосибирск', 1600000),
    ('Екатеринбург', 1500000),
    ('Нижний Новгород', 1200000),
    ('Самара', 1150000),
    ('Ростов-на-Дону', 1130000),
    ('Уфа', 1120000),
    ('Красноярск', 1100000),
    ('Пермь', 1050000),
    ('Воронеж', NULL),
    ('Саратов', NULL);

-- Клиенты (с датами рождения и NULL)
INSERT INTO clients (phone, name, city_id, birth_date) VALUES
    ('991234567', 'Николай', 1, '1980-05-10'),
    ('112345678', 'Елена', 2, '1992-08-22'),
    ('993456789', 'Дмитрий', 1, '1985-11-03'),
    ('434567890', 'Анна', 3, NULL),
    ('115678901', 'Алексей', 2, '1978-03-15'),
    ('836789012', 'Ольга', 4, '1995-07-19'),
    ('437890123', 'Сергей', 5, NULL),
    ('998901234', 'Татьяна', 1, '1988-12-01'),
    ('439012345', 'Андрей', 3, '1991-04-25'),
    ('310123456', 'Мария', 6, '1983-09-12'),
    -- Новые клиенты
    ('991112233', 'Ирина', 1, '1985-06-15'),
    ('112223344', 'Павел', 2, '1990-11-20'),
    ('433334455', 'Светлана', 3, NULL),
    ('834445566', 'Виктор', 4, NULL);

-- Заказы (с датой, временем и статусом)
INSERT INTO orders (client_phone, flower_id, color_code, quantity, order_ts, status) VALUES
    -- Первые 9 — доставленные
    ('991234567', 2, 're', 5, '2026-02-10 10:15:00', 'доставлен'),
    ('112345678', 1, 'pi', 3, '2026-02-12 14:30:00', 'доставлен'),
    ('993456789', 5, 'wh', 7, '2026-02-15 09:45:00', 'доставлен'),
    ('991234567', 3, 'ye', 3, '2026-02-18 16:20:00', 'доставлен'),
    ('434567890', 2, 're', 11, '2026-02-20 12:10:00', 'доставлен'),
    ('115678901', 4, 'pu', 5, '2026-02-21 18:05:00', 'доставлен'),
    ('112345678', 6, 'or', 9, '2026-02-23 11:40:00', 'доставлен'),
    ('836789012', 1, 're', 7, '2026-02-25 13:25:00', 'доставлен'),
    ('437890123', 7, 'bo', 11, '2026-02-26 15:55:00', 'доставлен'),

    -- Следующие 6 — новые
    ('993456789', 2, 'ye', 11, '2026-02-27 08:15:00', 'новый'),
    ('998901234', 5, 'wh', 3, '2026-03-01 17:30:00', 'новый'),
    ('439012345', 3, 'pi', 5, '2026-03-02 10:45:00', 'новый'),
    ('434567890', 8, 'wh', 15, '2026-03-03 12:00:00', 'новый'),
    ('310123456', 1, 're', 5, '2026-03-05 19:20:00', 'новый'),
    ('112345678', 4, 'pu', 3, '2026-03-07 14:35:00', 'новый'),

    -- Дополнительные — в доставке и отменённые
    ('991234567', 3, 'ye', 3, '2026-03-10 11:20:00', 'в доставке'),
    ('112345678', 5, 'wh', 1, '2026-03-11 13:45:00', 'в доставке'),
    ('993456789', 1, 're', 3, '2026-03-12 09:10:00', 'в доставке'),
    ('434567890', 4, 'pu', 3, '2026-03-13 16:30:00', 'отменён'),
    ('115678901', 2, 're', 3, '2026-03-14 12:00:00', 'отменён'),
    ('836789012', 7, 'bo', 1, '2026-03-15 14:15:00', 'отменён');

-- =============================================
-- Проверочный запрос
-- =============================================
SELECT
    o.id AS order_id,
    c.name AS client,
    c.phone,
    c.birth_date,
    f.name AS flower,
    col.name AS color,
    o.quantity,
    o.order_ts,
    o.status,
    ct.name AS city,
    ct.population
FROM orders o
JOIN clients c ON o.client_phone = c.phone
JOIN flowers f ON o.flower_id = f.id
JOIN colors col ON o.color_code = col.code
JOIN cities ct ON c.city_id = ct.id
ORDER BY o.order_ts
LIMIT 5;

-- =============================================
-- Дополнительный запрос: распределение по статусам
-- =============================================
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY order_count DESC;

-- https://github.com/atvcross/posgreesqlbook/blob/411ab55216f0edc01b3d9feefb01c8eb95ff09ab/employees.sql
-- =============================================
-- Шаг 4. Создание таблицы employees и заполнение данными
-- Для книги «PostgreSQL от новичка до профессионала»
-- =============================================

-- Создание таблицы employees
CREATE TABLE IF NOT EXISTS employees (
    id SERIAL PRIMARY KEY,
    head_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    position TEXT,
    salary NUMERIC
);

-- Вставка данных
INSERT INTO employees (id, head_id, name, position, salary) VALUES
    (1, 1, 'Анна', 'Директор', 100000),
    (2, 1, 'Борис', 'Менеджер', 70000),
    (3, 1, 'Виктор', 'Менеджер', 70000),
    (4, 2, 'Галина', 'Продавец', 50000),
    (5, 2, 'Дмитрий', 'Продавец', 50000),
    (6, 3, 'Елена', 'Продавец', 50000),
    (7, 2, 'Жанна', 'Продавец', 50000),
    (8, 3, 'Зоя', 'Продавец', 50000),
    (9, 1, 'Иван', 'Аналитик', 60000),
    (10, 9, 'Кирилл', 'Стажёр', 30000);

-- Проверочный запрос: вывести все строки
SELECT * FROM employees;

-- Исходные строки содержат явные id, поэтому начинаем новые вставки после них.
SELECT setval(pg_get_serial_sequence('public.employees', 'id'), max(id))
FROM public.employees;
COMMIT;

-- Мартин Грубер, «Понимание SQL» (1993), приложение E, стр. 283 PDF.
-- Даты в таблице 3 напечатаны в порядке месяц/день/год.
CREATE DATABASE gruber;
ALTER DATABASE gruber SET DateStyle TO 'ISO, MDY';
\connect gruber
BEGIN;

CREATE TABLE salespeople (
    snum integer PRIMARY KEY,
    sname text,
    city text,
    comm numeric(4,2)
);

CREATE TABLE customers (
    cnum integer PRIMARY KEY,
    cname text,
    city text,
    rating integer,
    snum integer REFERENCES salespeople (snum)
);

CREATE TABLE orders (
    onum integer PRIMARY KEY,
    amt numeric(12,2),
    odate date,
    cnum integer REFERENCES customers (cnum),
    snum integer REFERENCES salespeople (snum)
);

INSERT INTO salespeople (snum, sname, city, comm) VALUES
    (1001, 'Peel', 'London', 0.12),
    (1002, 'Serres', 'San Jose', 0.13),
    (1004, 'Motika', 'London', 0.11),
    (1007, 'Rifkin', 'Barcelona', 0.15),
    (1003, 'Axelrod', 'New York', 0.10);

INSERT INTO customers (cnum, cname, city, rating, snum) VALUES
    (2001, 'Hoffman', 'London', 100, 1001),
    (2002, 'Giovanni', 'Rome', 200, 1003),
    (2003, 'Liu', 'San Jose', 200, 1002),
    (2004, 'Grass', 'Berlin', 300, 1002),
    (2006, 'Clemens', 'London', 100, 1001),
    (2008, 'Cisneros', 'San Jose', 300, 1007),
    (2007, 'Pereira', 'Rome', 100, 1004);

INSERT INTO orders (onum, amt, odate, cnum, snum) VALUES
    (3001, 18.69, DATE '1990-10-03', 2008, 1007),
    (3003, 767.19, DATE '1990-10-03', 2001, 1001),
    (3002, 1900.10, DATE '1990-10-03', 2007, 1004),
    (3005, 5160.45, DATE '1990-10-03', 2003, 1002),
    (3006, 1098.16, DATE '1990-10-03', 2008, 1007),
    (3009, 1713.23, DATE '1990-10-04', 2002, 1003),
    (3007, 75.75, DATE '1990-10-04', 2004, 1002),
    (3008, 4723.00, DATE '1990-10-05', 2006, 1001),
    (3010, 1309.95, DATE '1990-10-06', 2004, 1002),
    (3011, 9891.88, DATE '1990-10-06', 2006, 1001);

COMMIT;
