-- pr14.sql · сортировка, фильтрация, поиск (SQLite)
-- Запросы только читают данные, базу не меняют.
-- Секции: 1.СОРТИРОВКА  2.ФИЛЬТР  3.LIKE  4.МНОГО ПОЛЕЙ  5.ИНВЕНТАРИЗАЦИЯ (10 запросов)

-- база (та же, что в pr19/pr18): создаётся пустой, чтобы файл был самодостаточным
PRAGMA foreign_keys = ON;
DROP TABLE IF EXISTS rentals;
DROP TABLE IF EXISTS tools;
DROP TABLE IF EXISTS clients;

CREATE TABLE clients (
  id    INTEGER PRIMARY KEY,
  name  TEXT NOT NULL,
  phone TEXT
);
CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL,
  category      TEXT NOT NULL,
  price_per_day INTEGER NOT NULL CHECK (price_per_day > 0)
);
CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     INTEGER NOT NULL CHECK (deposit >= 0)
);
CREATE INDEX idx_rentals_client ON rentals(client_id);
CREATE INDEX idx_rentals_tool   ON rentals(tool_id);

INSERT INTO clients VALUES
  (1, 'Ковалёва Мария', '+7-913-100-01-01'),
  (2, 'Абрамов Пётр',   '+7-913-100-02-02'),
  (3, 'Соколова Анна',  NULL);
INSERT INTO tools VALUES
  (1, 'Дрель ударная',  'электро', 150),
  (2, 'Шуруповёрт',     'электро', 120),
  (3, 'Перфоратор',     'электро', 250),
  (4, 'Пила',           'ручной',   80),
  (5, 'Молоток',        'ручной',   60);
INSERT INTO rentals VALUES
  (1, 1, 1, '2026-11-03', '2026-11-05', 300),
  (2, 2, 2, '2026-11-03', NULL,         200),
  (3, 3, 5, '2026-11-04', '2026-11-06', 150),
  (4, 1, 4, '2026-11-05', '2026-11-07', 100),
  (5, 2, 3, '2026-11-06', NULL,         400),
  (6, 3, 1, '2026-11-10', '2026-11-12', 300);

-- ============ 1. СОРТИРОВКА ============
-- топ-3 дорогих: ORDER BY price DESC, потом LIMIT 3 берёт первые три строки
SELECT name, price_per_day FROM tools
ORDER BY price_per_day DESC
LIMIT 3;
-- Перфоратор 250 · Дрель ударная 150 · Шуруповёрт 120

-- два ключа: сначала категория по алфавиту (электро раньше ручной),
-- внутри группы — от дорогих к дешёвым. Поменяй ключи местами — группы станут другими.
SELECT category, name, price_per_day FROM tools
ORDER BY category, price_per_day DESC;
-- электро: Перфоратор 250, Дрель 150, Шуруповёрт 120 · ручной: Пила 80, Молоток 60

-- страница: пропустить 4, показать 2 (LIMIT сколько, OFFSET сколько пропустить)
SELECT name, price_per_day FROM tools
ORDER BY price_per_day DESC
LIMIT 2 OFFSET 4;
-- Шуруповёрт 120 · Пила 80   (SQL Server: ORDER BY … OFFSET 4 ROWS FETCH NEXT 2 ROWS ONLY)

-- сортировка по дате возврата: NULL встаёт в начале (NULL < любое значение)
SELECT id, tool_id, rent_date, return_date FROM rentals
ORDER BY return_date;
-- сначала 2 и 5 (return_date NULL — на руках), потом по датам: 2026-11-05, 06, 07, 12

-- выдача: по убыванию залога, при равном залоге — по дате выдачи
SELECT id, client_id, deposit, rent_date FROM rentals
ORDER BY deposit DESC, rent_date;
-- 400 (2) · 300 (1, 03-11 раньше 6, 10-11) · 200 · 150 · 100 · 300 у id=6 уходит после id=1

-- ============ 2. ФИЛЬТР ============
-- диапазон
SELECT name, price_per_day FROM tools
WHERE price_per_day BETWEEN 60 AND 500
ORDER BY price_per_day;
-- все пять: 60…250 (BETWEEN включает границы)

-- список
SELECT * FROM rentals WHERE client_id IN (1, 2, 3);
-- все 6 строк: у нас клиенты только 1–3

-- пустота: невозвращённые
SELECT * FROM rentals WHERE return_date IS NULL;
-- 2 строки: id 2 и 5 (на руках)

-- ловушка: = NULL не работает никогда
SELECT COUNT(*) FROM rentals WHERE return_date = NULL;
-- 0 строк: NULL — метка «неизвестно», сравнение с ним не даёт истины

-- скобки меняют смысл: (клиент 1 ИЛИ клиент 2) И не возвращено
SELECT * FROM rentals
WHERE (client_id = 1 OR client_id = 2) AND return_date IS NULL;
-- 1 строка: id 2 (у клиента 1 невозвращённых нет)

-- без скобок: читается как client_id=1 ИЛИ (client_id=2 И не возвращено)
SELECT * FROM rentals
WHERE client_id = 1 OR client_id = 2 AND return_date IS NULL;
-- 3 строки: id 1, 4 (клиент 1 — целиком) и id 2; id 5 отсекается AND у клиента 2

-- даты ноября как текст: ГГГГ-ММ-ДД сравнивается лексикографически и правильно
SELECT id, rent_date FROM rentals
WHERE rent_date BETWEEN '2026-11-01' AND '2026-11-30'
ORDER BY rent_date;
-- все 6: выдачи ноября

-- две категории через IN
SELECT name, category FROM tools
WHERE category IN ('электро', 'ручной')
ORDER BY name;
-- все 5 (обе категории в базе — весь каталог)

-- клиенты без телефона
SELECT id, name, phone FROM clients WHERE phone IS NULL;
-- 3 | Соколова Анна

-- ============ 3. LIKE ============
-- начинается с «Дрел»
SELECT name FROM tools WHERE name LIKE 'Дрел%';
-- Дрель ударная

-- содержит «олоток» в любом месте
SELECT name FROM tools WHERE name LIKE '%олоток%';
-- Молоток

-- регистр: заглавная в середине шаблона
SELECT name FROM tools WHERE name LIKE '%Молоток%';
-- Молоток (1 строка)

-- строчная первая буква — столько же?
SELECT name FROM tools WHERE name LIKE '%молоток%';
-- SQLite по умолчанию НЕ различает регистр для кириллицы в LIKE → тоже Молоток (1 строка).
-- Где LIKE регистрочувствителен — вернуло бы 0; тогда надёжно: '%Молоток%' OR '%молоток%'

-- ё против е: «Петр» не найдёт «Пётр» и наоборот
SELECT id, name FROM clients WHERE name LIKE 'Пет_р%';
-- _ совпадает и с е, и с ё → Абрамов Пётр (id=2). Шаблон «Пет_р» — один запрос на оба написания.

-- группа по подстроке: ручной инструмент для дерева/металла — по названию
SELECT name, category FROM tools
WHERE name LIKE '%Пил%' OR category LIKE '%ручной%'
ORDER BY name;
-- Пила, Молоток (ручной) — осмысленная группа базы

-- ============ 4. ПО НЕСКОЛЬКИМ ПОЛЯМ ============
-- OR: инструмент 5 ИЛИ клиент 3
SELECT * FROM rentals WHERE tool_id = 5 OR client_id = 3;
-- id 3 (tool 5), id 6 (client 3) — две половины условия, одна выборка

-- AND: дорого И давно
SELECT * FROM rentals WHERE deposit >= 250 AND rent_date < '2026-11-05';
-- id 1 (300, 03-11) — обе половины должны выполняться; id 5 (400, 06-11) отсечён датой

-- два шага: имя → номер → выдачи (имя хранится один раз — в clients)
SELECT id, name FROM clients WHERE name LIKE '%Петр%';
-- 2 | Абрамов Пётр

SELECT * FROM rentals WHERE client_id = 2;
-- id 2 и 5 — выдачи Абрамова

-- то же для инструмента: часть названия → номер → выдачи
SELECT id, name FROM tools WHERE name LIKE '%Шуруп%';
-- 2 | Шуруповёрт

SELECT * FROM rentals WHERE tool_id = 2;
-- id 2 — одна выдача

-- AND + OR + скобки в одном WHERE: невозвращённые, клиент 1 или 3, залог >= 200
SELECT id, client_id, deposit, return_date FROM rentals
WHERE return_date IS NULL
  AND (client_id = 1 OR client_id = 3)
  AND deposit >= 200;
-- пусто: невозвращённые — у клиента 2 (id 2, 5), а он не в скобках.
-- осмысленный вопрос к базе: «у клиентов 1 или 3 невозвращённого с залогом ≥200 нет»

-- повторы: у кого вообще были выдачи
SELECT DISTINCT client_id FROM rentals ORDER BY client_id;
-- 1 · 2 · 3

-- ============ 5. ИНВЕНТАРИЗАЦИЯ: ДЕСЯТЬ ЗАПРОСОВ ============
-- [1] сортировка по двум колонкам: категория ↑, цена ↓
SELECT category, name, price_per_day FROM tools
ORDER BY category, price_per_day DESC;
-- электро: 250,150,120 · ручной: 80,60

-- [2] страница LIMIT/OFFSET: 2-я страница по 2 строки от дорогих к дешёвым
SELECT name, price_per_day FROM tools
ORDER BY price_per_day DESC
LIMIT 2 OFFSET 2;
-- Дрель ударная 150 · Шуруповёрт 120

-- [3] сортировка с NULL в ключе: невозвращённые в начале
SELECT id, return_date FROM rentals ORDER BY return_date;
-- NULL, NULL, затем 05,06,07,12

-- [4] BETWEEN по другой таблице: залог от 150 до 400
SELECT id, deposit FROM rentals
WHERE deposit BETWEEN 150 AND 400
ORDER BY deposit;
-- 150 (3) · 200 (2) · 300 (1) · 300 (6) · 400 (5)

-- [5] IN по третьей таблице: клиенты 1 и 3
SELECT id, name FROM clients WHERE id IN (1, 3);
-- Ковалёва Мария, Соколова Анна

-- [6] IS NULL по clients: без телефона
SELECT id, name FROM clients WHERE phone IS NULL;
-- 3 | Соколова Анна

-- [7] LIKE с проверкой регистра: заглавная и строчная первая буква
SELECT name FROM tools WHERE name LIKE '%Молоток%';
-- Молоток (SQLite LIKE не различает регистр кириллицы — 1 строка, не 0)

-- [8] LIKE с «_» в шаблоне: ровно один символ на месте _
SELECT name FROM tools WHERE name LIKE '_ре%';
-- Дрель ударная (Д + «ре»); Шуруповёрт не подходит — второй символ «у»

-- [9] составной: AND + OR + скобки — дорогое невозвращённое у клиентов 1 или 2
SELECT id, client_id, deposit FROM rentals
WHERE return_date IS NULL
  AND (client_id = 1 OR client_id = 2)
  AND deposit >= 200;
-- id 2 (200) и id 5 (400): невозвращённые у клиента 2, залог проходит

-- [10] двухшаговый поиск по имени: часть имени → номер → выдачи
SELECT id FROM clients WHERE name LIKE '%Сокол%';
-- 3
SELECT * FROM rentals WHERE client_id = 3;
-- id 3 (Пила, возвращена) и id 6 (Дрель, возвращена)
