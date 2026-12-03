-- Таблица платежей с ограничениями
CREATE TABLE payments (
  id        INTEGER PRIMARY KEY,
  rental_id INTEGER NOT NULL REFERENCES rentals(id),
  amount    REAL    NOT NULL CHECK (amount > 0),
  method    TEXT    NOT NULL CHECK (method IN ('наличные', 'карта', 'перевод')),
  receipt   TEXT    UNIQUE,
  paid_at   TEXT    NOT NULL DEFAULT (date('now'))
);

INSERT INTO payments (rental_id, amount, method, receipt) VALUES (1, 500, 'карта', 'ЧК-0001');
INSERT INTO payments (rental_id, amount, method)         VALUES (3, 100, 'наличные');
INSERT INTO payments (rental_id, amount, method, receipt) VALUES (2, 400, 'карта', NULL);

SELECT * FROM payments;

-- Попытки нарушения
INSERT INTO payments (rental_id, method) VALUES (2, 'наличные');
-- NOT NULL constraint failed: payments.amount
INSERT INTO payments (rental_id, amount, method) VALUES (2, NULL, 'наличные');
-- NOT NULL constraint failed: payments.amount
INSERT INTO payments (rental_id, amount, method, receipt) VALUES (4, -400, 'наличные', 'ЧК-0004');
-- CHECK constraint failed: amount > 0
INSERT INTO payments (rental_id, amount, method) VALUES (4, 300, 'бартер');
-- CHECK constraint failed: method IN (...)
INSERT INTO payments (rental_id, amount, method, receipt) VALUES (4, 300, 'перевод', 'ЧК-0001');
-- UNIQUE constraint failed: payments.receipt
UPDATE payments SET method = 'бартер' WHERE id = 1;
-- CHECK constraint failed: method IN (...)
SELECT COUNT(*) FROM payments;   -- 3

UPDATE payments SET amount = 0 WHERE id = 1;
-- CHECK constraint failed: amount > 0

-- ALTER TABLE
ALTER TABLE payments ADD COLUMN tip REAL NOT NULL DEFAULT 0 CHECK (tip >= 0);
SELECT id, amount, tip FROM payments;
ALTER TABLE payments DROP COLUMN tip;

ALTER TABLE payments ADD CONSTRAINT chk_amount CHECK (amount <= 100000);
-- near "CONSTRAINT": syntax error  (SQLite так не умеет)

-- Пересоздание: снимаем CHECK (amount > 0)
PRAGMA foreign_keys = off;
BEGIN TRANSACTION;
CREATE TABLE payments_new (
  id INTEGER PRIMARY KEY, rental_id INTEGER NOT NULL REFERENCES rentals(id),
  amount REAL NOT NULL, method TEXT NOT NULL CHECK (method IN ('наличные', 'карта', 'перевод')),
  receipt TEXT UNIQUE, paid_at TEXT NOT NULL DEFAULT (date('now'))
);
INSERT INTO payments_new (id, rental_id, amount, method, receipt, paid_at)
  SELECT id, rental_id, amount, method, receipt, paid_at FROM payments;
DROP TABLE payments;
ALTER TABLE payments_new RENAME TO payments;
COMMIT;
PRAGMA foreign_keys = on;

INSERT INTO payments (rental_id, amount, method) VALUES (5, -50, 'наличные');

-- Числа
SELECT 10 / 3;
SELECT 10.0 / 3;
SELECT AVG(amount) FROM payments;
SELECT ROUND(AVG(amount), 2) FROM payments;
SELECT CAST(400.9 AS INTEGER);
SELECT printf('%.2f', amount) FROM payments;

-- Даты
SELECT id, rent_date, strftime('%d.%m.%Y', rent_date) FROM rentals ORDER BY id;
SELECT id, rent_date, return_date, julianday(return_date) - julianday(rent_date) AS days
  FROM rentals WHERE return_date IS NOT NULL;
SELECT COUNT(*) FROM rentals WHERE rent_date >= '2026-11-05';
SELECT COUNT(*) FROM rentals WHERE rent_date >= '05.11.2026';

-- Итоговая таблица: брони
CREATE TABLE bookings (
  id        INTEGER PRIMARY KEY,
  tool_id   INTEGER NOT NULL REFERENCES tools(id),
  client_id INTEGER NOT NULL REFERENCES clients(id),
  booked_at TEXT    NOT NULL DEFAULT (date('now')),
  days      INTEGER NOT NULL CHECK (days BETWEEN 1 AND 30),
  status    TEXT    NOT NULL CHECK (status IN ('активна', 'отменена', 'завершена')),
  code      TEXT    UNIQUE
);

INSERT INTO bookings (tool_id, client_id, days, status, code) VALUES (1, 1, 5, 'активна', 'BR-0001');
INSERT INTO bookings (tool_id, client_id, days, status)       VALUES (2, 2, 3, 'активна');
INSERT INTO bookings (tool_id, client_id, days, status, code) VALUES (3, 3, 7, 'завершена', NULL);

INSERT INTO bookings (tool_id, client_id, days, status) VALUES (1, 1, 0, 'активна');
-- CHECK constraint failed: days BETWEEN 1 AND 30
INSERT INTO bookings (tool_id, client_id, days, status) VALUES (1, 1, 5, 'черновик');
-- CHECK constraint failed: status IN (...)
INSERT INTO bookings (tool_id, client_id, days, status, code) VALUES (1, 1, 5, 'активна', 'BR-0001');
-- UNIQUE constraint failed: bookings.code

SELECT ROUND(AVG(days), 2) FROM bookings;
SELECT id, booked_at, strftime('%d.%m.%Y', booked_at) FROM bookings ORDER BY id;
