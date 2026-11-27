v_price — прайс-лист инструментов цена за день.
v_open — невозвращённые выдачи.
v_rentals_full — карточка выдачи с именами клиента и инструмента.
v_client_deposits — сводка по клиентам: количество выдач и общая сумма залогов.
v_open_full — открытые выдачи сразу с именами.

Уточняющие запросы поверх видов:

Дорогой прайс: SELECT * FROM v_price WHERE price_per_day > 200;
Открытые выдачи по сумме залога: SELECT * FROM v_open ORDER BY deposit DESC;
Активные клиенты: SELECT * FROM v_client_deposits WHERE rentals_cnt > 1;

Изменение вида: Родной способ изменения — удалить и создать заново. Проверка:

sql
Копировать
DROP VIEW IF EXISTS v_price;
CREATE VIEW v_price AS SELECT name, price_per_day, category FROM tools;
SELECT * FROM v_price;

Попытки использовать ALTER VIEW или CREATE OR REPLACE VIEW вызывают ошибку синтаксиса near "VIEW" / near "OR".

Удаление вспомогательного вида:

sql
Копировать
DROP VIEW IF EXISTS v_open_full;
-- Остальные виды остаются рабочими.
