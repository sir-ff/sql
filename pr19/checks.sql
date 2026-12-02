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
