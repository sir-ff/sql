-- Архив выдач
CREATE TABLE rentals_archive (
    id INTEGER PRIMARY KEY,
    client_id INTEGER NOT NULL,
    tool_id INTEGER NOT NULL,
    rent_date TEXT NOT NULL,
    return_date TEXT NOT NULL,
    deposit INTEGER NOT NULL
);

INSERT INTO rentals_archive (id, client_id, tool_id, rent_date, return_date, deposit)
SELECT id, client_id, tool_id, rent_date, return_date, deposit
FROM rentals
WHERE return_date IS NOT NULL;

SELECT COUNT(*) FROM rentals WHERE return_date IS NOT NULL;
SELECT COUNT(*) FROM rentals_archive;

-- Колонка qty
ALTER TABLE tools ADD COLUMN qty INTEGER NOT NULL DEFAULT 1;

SELECT id, name, price_per_day FROM tools WHERE price_per_day >= 150;
UPDATE tools SET qty = 2 WHERE price_per_day >= 150;
SELECT id, name, qty FROM tools ORDER BY id;

-- Отчёты
SELECT r.id, c.name AS client, t.name AS tool, r.rent_date
FROM rentals r
JOIN clients c ON r.client_id = c.id
JOIN tools t ON r.tool_id = t.id
WHERE r.return_date IS NULL
ORDER BY r.rent_date;

SELECT method, COUNT(*) AS cnt, ROUND(SUM(amount), 2) AS sum_amount
FROM payments
GROUP BY method
ORDER BY sum_amount DESC;

SELECT t.name, r.deposit
FROM rentals r
JOIN tools t ON r.tool_id = t.id
ORDER BY r.deposit DESC
LIMIT 3;

SELECT * FROM clients WHERE phone IS NULL;

SELECT t.name, COUNT(r.id) AS cnt
FROM tools t
JOIN rentals r ON t.id = r.tool_id
GROUP BY t.id, t.name
HAVING COUNT(r.id) >= 2;

-- Чистка с откатом
BEGIN;
DELETE FROM rentals WHERE return_date IS NOT NULL;
ROLLBACK;

BEGIN;

CREATE TABLE payments_archive (
    id INTEGER PRIMARY KEY,
    rental_id INTEGER NOT NULL,
    amount REAL NOT NULL,
    method TEXT NOT NULL,
    receipt TEXT,
    paid_at TEXT NOT NULL
);

INSERT INTO payments_archive (id, rental_id, amount, method, receipt, paid_at)
SELECT p.id, p.rental_id, p.amount, p.method, p.receipt, p.paid_at
FROM payments p
JOIN rentals r ON p.rental_id = r.id
WHERE r.return_date IS NOT NULL;

DELETE FROM payments
WHERE rental_id IN (SELECT id FROM rentals_archive);

DELETE FROM rentals WHERE return_date IS NOT NULL;

COMMIT;

SELECT COUNT(*) FROM rentals;
SELECT COUNT(*) FROM rentals_archive;
SELECT COUNT(*) FROM payments;
SELECT COUNT(*) FROM payments_archive;
