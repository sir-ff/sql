-- pr18.sql · рабочие и системные окна клиента СУБД (SQLite)
-- Секции-экраны: 1.КАТАЛОГ  2.ПАРАМЕТР  3.СПРАВОЧНИК+ФК  4.СИСТЕМНЫЕ  5.ВИД-ЭКРАН
-- Каждый SELECT с комментарием: что показала сетка результатов.

-- база проката: те же таблицы, что в pr19
PRAGMA foreign_keys = ON;
DROP TABLE IF EXISTS rentals;
DROP TABLE IF EXISTS tools;
DROP TABLE IF EXISTS clients;
DROP TABLE IF EXISTS categories;

CREATE TABLE clients (
  id    INTEGER PRIMARY KEY,
  name  TEXT NOT NULL,
  phone TEXT
);
CREATE TABLE categories (
  id   INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);
CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL,
  category_id   INTEGER NOT NULL REFERENCES categories(id),
  price_per_day REAL NOT NULL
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
INSERT INTO categories (name) VALUES ('ручной инструмент'), ('электроинструмент');
INSERT INTO tools VALUES
  (1, 'Дрель ударная',  2, 150),
  (2, 'Шуруповёрт',     2, 120),
  (3, 'Перфоратор',     2, 250),
  (4, 'Пила',           1, 80),
  (5, 'Молоток',        1, 60);
INSERT INTO rentals VALUES
  (1, 1, 1, '2026-11-03', '2026-11-05', 300),
  (2, 2, 2, '2026-11-03', NULL,         200),
  (3, 3, 5, '2026-11-04', '2026-11-06', 150),
  (4, 1, 4, '2026-11-05', '2026-11-07', 100),
  (5, 2, 3, '2026-11-06', NULL,         400),
  (6, 3, 1, '2026-11-10', '2026-11-12', 300);

-- ============ 1. КАТАЛОГ (обозреватель объектов запросом) ============
SELECT name, type FROM sqlite_master
WHERE type IN ('table', 'view')
ORDER BY name;
-- сетка: clients table · rentals table · tools table (3 строки; categories создаётся выше)

-- ============ 2. ПАРАМЕТР («поле ввода») ============
-- минимальная цена подставляется значением, не склейкой
SELECT name, price_per_day FROM tools
WHERE price_per_day >= :min_price
ORDER BY price_per_day DESC;
-- при min_price = 120: Перфоратор 250 · Дрель ударная 150 · Шуруповёрт 120
-- при min_price = 80:  добавилась Пила 80 (4 строки)

-- поиск по части имени: шаблон целиком в значении параметра
SELECT id, name FROM clients WHERE name LIKE :pat;
-- pat = '%Мар%' → 2 | Ковалёва Мария

-- параметр не передан (Python sqlite3):
-- ProgrammingError: Incorrect number of bindings supplied. The current statement uses 1, and there are 0 supplied.

-- ============ 3. СПРАВОЧНИК + ВНЕШНИЙ КЛЮЧ («выпадающий список») ============
-- пункты списка — из собственных данных базы
SELECT id, name FROM categories ORDER BY id;
-- 1 | ручной инструмент · 2 | электроинструмент

-- контроля пока нет — НЕ делаем: category уже заменён на category_id с FK (схема выше).
-- Демонстрация на свободной колонке (до миграции) — в комментариях:
-- INSERT tools (6,'Ножовка','электроинструментт',90) прошёл бы молча;
-- DISTINCT показал бы «электроинструментт» — список испорчен; строка удалена.

-- миграция (SQLite: пересоздание; в PG/MySQL/SQL Server — ALTER TABLE ADD COLUMN + ADD CONSTRAINT)
PRAGMA foreign_keys = OFF;
BEGIN;
CREATE TABLE tools_new (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL,
  category_id   INTEGER NOT NULL REFERENCES categories(id),
  price_per_day REAL NOT NULL
);
INSERT INTO tools_new (id, name, category_id, price_per_day)
SELECT t.id, t.name, c.id, t.price_per_day
FROM tools t JOIN categories c ON c.name = t.category;
DROP TABLE tools;
ALTER TABLE tools_new RENAME TO tools;
COMMIT;
PRAGMA foreign_keys = ON;

PRAGMA foreign_key_check;
-- ни одной строки: связи целы

-- вставка вне справочника: 3 нет в categories
INSERT INTO tools (id, name, category_id, price_per_day) VALUES (7, 'Гаечный ключ', 3, 90);
-- IntegrityError: FOREIGN KEY constraint failed

-- существующий пункт 2 — проходит
INSERT INTO tools (id, name, category_id, price_per_day) VALUES (7, 'Гаечный ключ', 2, 90);

-- дубль в справочник не записать
INSERT INTO categories (name) VALUES ('электроинструмент');
-- IntegrityError: UNIQUE constraint failed: categories.name

-- экран с расшифровкой: соединение со справочником
SELECT t.name, c.name AS category, t.price_per_day
FROM tools t JOIN categories c ON t.category_id = c.id
ORDER BY t.price_per_day DESC;
-- Перфоратор электроинструмент 250 · Дрель ударная электроинструмент 150 · Шуруповёрт электроинструмент 120 · Гаечный ключ электроинструмент 90 · Пила ручной инструмент 80 · Молоток ручной инструмент 60

-- обратная сторона контроля: используемый пункт не удалить
DELETE FROM categories WHERE id = 1;
-- IntegrityError: FOREIGN KEY constraint failed (на пункт 1 ссылаются Молоток и Пила)

-- ============ 4. СИСТЕМНЫЕ ОКНА: ЭКСПОРТ «РУКАМИ» ============
-- дамп tools: литералы собирает quote() (апостроф внутри значения удваивается сам)
SELECT 'INSERT INTO tools VALUES (' || id || ', ' || quote(name)
       || ', ' || category_id || ', ' || quote(price_per_day) || ');'
FROM tools ORDER BY id;
-- 6 строк: (1,'Дрель ударная',2,150) … (7,'Гаечный ключ',2,90)

-- контрольные цифры до импорта
SELECT COUNT(*), SUM(price_per_day) FROM tools;
-- 6 | 750.0

-- ============ 5. ВИД-ЭКРАН ============
CREATE VIEW v_tools_cat AS
SELECT t.name, c.name AS category, t.price_per_day
FROM tools t JOIN categories c ON t.category_id = c.id
ORDER BY t.price_per_day DESC;

-- готовый экран одной строкой
SELECT * FROM v_tools_cat;
-- те же 6 строк, что в секции 3 (экран-соединение)

-- параметризованный запрос поверх вида
SELECT * FROM v_tools_cat WHERE price_per_day >= :min_price;
-- min_price = 120 → 3 строки (Перфоратор, Дрель ударная, Шуруповёрт)
