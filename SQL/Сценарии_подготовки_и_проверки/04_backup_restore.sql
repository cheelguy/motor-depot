-- Создание копии: sqlite3 lab6.db ".backup backup/lab6_backup.db"
-- Восстановление: sqlite3 backup/lab6_restored.db ".restore backup/lab6_backup.db"
PRAGMA integrity_check;
PRAGMA foreign_key_check;

SELECT 'restored rows', (SELECT count(*) FROM vehicle),
       (SELECT count(*) FROM employee), (SELECT count(*) FROM repair);
