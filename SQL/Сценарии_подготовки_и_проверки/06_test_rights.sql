-- Проверка SQL-модели прав. Каждая операция проверяет флаг конкретного пункта.
PRAGMA foreign_keys = ON;
.headers on
.mode box

CREATE TEMP TABLE passed (
  test TEXT NOT NULL,
  actual INTEGER NOT NULL,
  expected INTEGER NOT NULL,
  CHECK (actual = expected)
);

INSERT INTO passed
SELECT s.login || ': ' || m.item_name,
       EXISTS (SELECT 1 FROM v_user_menu v
               WHERE v.login = s.login AND v.menu_id = s.menu_id),
       s.allowed
FROM (
  SELECT 'ivanov' AS login, 21 AS menu_id, 1 AS allowed
  UNION ALL SELECT 'petrova',    11, 1
  UNION ALL SELECT 'petrova',    21, 0
  UNION ALL SELECT 'smirnov',    33, 1
  UNION ALL SELECT 'smirnov',    34, 0
  UNION ALL SELECT 'kuznetsova', 34, 1
  UNION ALL SELECT 'kuznetsova', 33, 0
  UNION ALL SELECT 'volkov',     21, 1
  UNION ALL SELECT 'volkov',     42, 0
  UNION ALL SELECT 'sokolov',    42, 1
  UNION ALL SELECT 'sokolov',    31, 0
) s
JOIN menu m USING (menu_id);

INSERT INTO passed
SELECT 'Пункты с отсутствующим источником', count(*), 0
FROM menu m WHERE source_name IS NOT NULL
 AND NOT EXISTS (SELECT 1 FROM sqlite_schema t
                 WHERE t.name = m.source_name AND t.type IN ('table', 'view'));

INSERT INTO passed
SELECT 'Права на разделы', count(*), 0
FROM user_right JOIN menu USING (menu_id) WHERE dll_name IS NULL;

INSERT INTO passed
SELECT 'R: smirnov читает пассажиропоток', count(*), 1
FROM passenger_flow
WHERE record_id = 1 AND EXISTS (
  SELECT 1 FROM v_user_rights WHERE login = 'smirnov' AND menu_id = 33 AND r = 1
);

INSERT INTO passed
SELECT 'R: kuznetsova читает пассажиропоток', count(*), 0
FROM passenger_flow
WHERE record_id = 1 AND EXISTS (
  SELECT 1 FROM v_user_rights WHERE login = 'kuznetsova' AND menu_id = 33 AND r = 1
);

BEGIN;
INSERT INTO route(route_number, route_name)
SELECT 'ЛР6-тест', 'Проверка добавления'
WHERE EXISTS (SELECT 1 FROM v_user_rights WHERE login = 'smirnov' AND menu_id = 31 AND w = 1);
INSERT INTO passed VALUES ('W: smirnov добавляет маршрут', changes(), 0);

INSERT INTO route(route_number, route_name)
SELECT 'ЛР6-тест', 'Проверка добавления'
WHERE EXISTS (SELECT 1 FROM v_user_rights WHERE login = 'ivanov' AND menu_id = 31 AND w = 1);
INSERT INTO passed VALUES ('W: ivanov добавляет маршрут', changes(), 1);

UPDATE employee SET apartment = 'ЛР6'
WHERE employee_id = 10 AND EXISTS (
  SELECT 1 FROM v_user_rights WHERE login = 'ivanov' AND menu_id = 11 AND e = 1
);
INSERT INTO passed VALUES ('E: ivanov изменяет сотрудника', changes(), 0);

UPDATE employee SET apartment = 'ЛР6'
WHERE employee_id = 10 AND EXISTS (
  SELECT 1 FROM v_user_rights WHERE login = 'petrova' AND menu_id = 11 AND e = 1
);
INSERT INTO passed VALUES ('E: petrova изменяет сотрудника', changes(), 1);

DELETE FROM route WHERE route_number = 'ЛР6-тест'
AND EXISTS (SELECT 1 FROM v_user_rights WHERE login = 'smirnov' AND menu_id = 31 AND d = 1);
INSERT INTO passed VALUES ('D: smirnov удаляет маршрут', changes(), 0);

DELETE FROM route WHERE route_number = 'ЛР6-тест'
AND EXISTS (SELECT 1 FROM v_user_rights WHERE login = 'ivanov' AND menu_id = 31 AND d = 1);
INSERT INTO passed VALUES ('D: ivanov удаляет маршрут', changes(), 1);
SELECT test AS Проверка, actual AS Получено, expected AS Ожидалось FROM passed;
ROLLBACK;
