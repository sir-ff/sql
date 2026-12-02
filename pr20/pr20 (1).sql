-- pr20.sql

-- Часть 1. Сырой SELECT
SELECT r.id, r.client_id, r.tool_id, c.name, t.name, r.deposit
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;
-- Шапка: два name, технические имена.

SELECT * FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;
-- 13 колонок: три id, два name, лишний phone.

-- Часть 2. Форма v_rent_card
CREATE VIEW v_rent_card AS
SELECT c.name AS "Клиент", t.name AS "Инструмент", r.rent_date AS "Выдано", r.deposit AS "Залог"
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

SELECT * FROM v_rent_card;

SELECT * FROM v_rent_card ORDER BY "Залог" DESC;   -- 800, 500, 400, 150, 100

-- Перестановка колонки: Залог перед Выдано.
DROP VIEW v_rent_card;
CREATE VIEW v_rent_card AS
SELECT c.name AS "Клиент", t.name AS "Инструмент", r.deposit AS "Залог", r.rent_date AS "Выдано"
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

-- Часть 3. Числа и даты
SELECT r.id, r.deposit * 100.0 / t.price_per_day AS pct_raw,
       ROUND(r.deposit * 100.0 / t.price_per_day, 1) AS pct,
       CAST(ROUND(r.deposit * 100.0 / t.price_per_day) AS INTEGER) AS pct_int
FROM rentals r JOIN tools t ON r.tool_id = t.id;

SELECT r.id, r.rent_date, substr(r.rent_date, 1, 7) AS month,
       substr(r.rent_date, 9, 2) || '.' || substr(r.rent_date, 6, 2) || '.' || substr(r.rent_date, 1, 4) AS ru
FROM rentals r;

-- Часть 4. Склейка и статус
SELECT c.name || ' — ' || t.name AS who FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

SELECT r.id, 'вернул ' || r.return_date AS status FROM rentals r;   -- выдачи 2, 4 → NULL

SELECT r.id, CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул ' || r.return_date END AS status FROM rentals r;

SELECT c.name || ' · ' || t.name || ' — ' || CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул ' || r.return_date END AS card
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

-- Часть 5. Изменить форму: +Статус, Выдано в конец
DROP VIEW v_rent_card;
CREATE VIEW v_rent_card AS
SELECT c.name AS "Клиент", t.name AS "Инструмент",
       CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул ' || r.return_date END AS "Статус",
       r.deposit AS "Залог", r.rent_date AS "Выдано"
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

SELECT * FROM v_rent_card;
SELECT "Клиент", "Статус" FROM v_rent_card ORDER BY "Залог" DESC;

-- Часть 6. Три формы
CREATE VIEW v_price_list AS
SELECT t.category AS "Категория", t.name AS "Название", ROUND(t.price_per_day, 2) AS "Цена" FROM tools t;

CREATE VIEW v_rent_card_ru AS
SELECT c.name AS "Клиент", t.name AS "Инструмент",
       CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул ' || r.return_date END AS "Статус",
       r.deposit AS "Залог",
       substr(r.rent_date, 9, 2) || '.' || substr(r.rent_date, 6, 2) || '.' || substr(r.rent_date, 1, 4) AS "Выдано"
FROM rentals r JOIN clients c ON r.client_id = c.id JOIN tools t ON r.tool_id = t.id;

CREATE VIEW v_client_summary AS
SELECT c.name AS "Имя", COALESCE(c.phone, '—') AS "Телефон", COUNT(r.id) AS "Выдач", SUM(r.deposit) AS "Сумма залогов"
FROM clients c LEFT JOIN rentals r ON c.id = r.client_id
GROUP BY c.id, c.name, c.phone;

SELECT * FROM v_price_list;
SELECT * FROM v_rent_card_ru;
SELECT * FROM v_client_summary;
SELECT "Имя", "Выдач" FROM v_client_summary ORDER BY "Выдач" DESC;
