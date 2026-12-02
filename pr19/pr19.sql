PRAGMA foreign_keys = ON;

-- ЧИСТКА
DROP TABLE IF EXISTS rentals;
DROP TABLE IF EXISTS tools;
DROP TABLE IF EXISTS clients;

-- СХЕМА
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

-- ДАННЫЕ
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

-- ПРОВЕРКИ
SELECT 'clients',  COUNT(*) FROM clients;       
SELECT 'tools',    COUNT(*) FROM tools;          
SELECT 'rentals',  COUNT(*) FROM rentals;        
SELECT 'on_hands', COUNT(*) FROM rentals WHERE return_date IS NULL;

PRAGMA foreign_key_check;                        

SELECT c.name, t.name, r.rent_date
FROM rentals r
JOIN clients c ON r.client_id = c.id
JOIN tools t   ON r.tool_id   = t.id
ORDER BY r.id
LIMIT 2;

-- Эксперименты: реальные сообщения SQLite
-- СХЕМА без ЧИСТКИ, 2-й запуск: Error: table clients already exists
-- чистка в прямом порядке:
-- Error: FOREIGN KEY constraint failed · clients осталась на месте
-- СХЕМА в обратном порядке: CREATE молча,
-- первый INSERT: Error: no such table: main.clients
-- Сбой в середине файла: применённое до сбоя остаётся,
-- остальное не выполняется; лечение — перезапуск файла целиком.
