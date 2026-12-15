-- Параметризованные запросы по заданию варианта (пункты 1–12 списка запросов).
-- Выполнять на рабочей базе после 01_Структура.sql и заполнения данными.
-- Текст запроса и описание параметров хранятся в базе; окно документа строит
-- поля ввода по таблице report_parameter и передаёт значения параметрами SQLite.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TABLE IF NOT EXISTS report_query (
  menu_id     INTEGER PRIMARY KEY REFERENCES menu(menu_id) ON DELETE CASCADE,
  query_text  TEXT NOT NULL CHECK (length(trim(query_text)) > 0),
  description TEXT
);

CREATE TABLE IF NOT EXISTS report_parameter (
  menu_id       INTEGER NOT NULL REFERENCES report_query(menu_id) ON DELETE CASCADE,
  position      INTEGER NOT NULL CHECK (position > 0),
  name          TEXT NOT NULL CHECK (name GLOB '[a-z]*' AND name NOT GLOB '*[^a-z_]*'),
  caption       TEXT NOT NULL,
  kind          TEXT NOT NULL CHECK (kind IN ('date', 'lookup', 'choice')),
  source        TEXT,
  default_value TEXT,
  required      INTEGER NOT NULL DEFAULT 1 CHECK (required IN (0, 1)),
  PRIMARY KEY (menu_id, position),
  UNIQUE (menu_id, name),
  CHECK ((kind = 'date') = (source IS NULL))
);

-- Запрос документа допускается только для команды модуля выходных документов.
CREATE TRIGGER IF NOT EXISTS trg_report_query_document BEFORE INSERT ON report_query
WHEN (SELECT dll_name IS NOT 'MotorDepot.Documents.dll' OR function_name IS NOT 'ShowReport'
      FROM menu WHERE menu_id = NEW.menu_id)
BEGIN
  SELECT RAISE(ABORT, 'Запрос задаётся только для пункта раздела «Документы».');
END;

-- Существующие документы ЛР6 читают свои представления.
INSERT INTO report_query(menu_id, query_text)
SELECT menu_id, 'SELECT * FROM lr6_report_' || substr('0' || (menu_id - 300), -2)
FROM menu
WHERE menu_id BETWEEN 301 AND 318 AND dll_name = 'MotorDepot.Documents.dll'
  AND menu_id NOT IN (SELECT menu_id FROM report_query);

-- Подменю запросов по заданию.
INSERT INTO menu(menu_id, parent_id, item_name, dll_name, function_name, display_order) VALUES
  (340, 300, 'Запросы по заданию', NULL, NULL, 18),
  (341, 340, '1. Водители по предприятию и автомашине', 'MotorDepot.Documents.dll', 'ShowReport', 1),
  (342, 340, '2. Распределение водителей по автомобилям', 'MotorDepot.Documents.dll', 'ShowReport', 2),
  (343, 340, '3. Пассажирский транспорт по маршрутам', 'MotorDepot.Documents.dll', 'ShowReport', 3),
  (344, 340, '4. Пробег за день, месяц или год', 'MotorDepot.Documents.dll', 'ShowReport', 4),
  (345, 340, '5. Число и стоимость ремонтов', 'MotorDepot.Documents.dll', 'ShowReport', 5),
  (346, 340, '6. Подчинённость: рабочие — бригадиры', 'MotorDepot.Documents.dll', 'ShowReport', 6),
  (347, 340, '7. Гаражное хозяйство по категориям', 'MotorDepot.Documents.dll', 'ShowReport', 7),
  (348, 340, '8. Грузоперевозки автомашины за период', 'MotorDepot.Documents.dll', 'ShowReport', 8),
  (349, 340, '9. Узлы и агрегаты, использованные при ремонте', 'MotorDepot.Documents.dll', 'ShowReport', 9),
  (350, 340, '10. Поступление и списание автотехники', 'MotorDepot.Documents.dll', 'ShowReport', 10),
  (351, 340, '11. Подчинённые бригадира', 'MotorDepot.Documents.dll', 'ShowReport', 11),
  (352, 340, '12. Работы специалиста за период', 'MotorDepot.Documents.dll', 'ShowReport', 12);

INSERT INTO report_query(menu_id, description, query_text) VALUES
(341, 'Перечень и общее число водителей по предприятию или по указанной автомашине на дату.', '
SELECT e.full_name AS водитель, lc.code AS категория_прав,
       d.driving_experience_years AS стаж_вождения,
       group_concat(v.registration_number, '', '') AS закреплённые_ТС,
       COUNT(*) OVER () AS всего_водителей
FROM driver d
JOIN employee e ON e.employee_id = d.employee_id
JOIN driver_license_category lc ON lc.license_category_id = d.license_category_id
LEFT JOIN driver_vehicle_assignment a ON a.driver_id = d.driver_id
     AND a.start_date <= $on_date AND (a.end_date IS NULL OR a.end_date >= $on_date)
LEFT JOIN vehicle v ON v.vehicle_id = a.vehicle_id
WHERE $vehicle_id IS NULL OR EXISTS (
      SELECT 1 FROM driver_vehicle_assignment x
      WHERE x.driver_id = d.driver_id AND x.vehicle_id = $vehicle_id
        AND x.start_date <= $on_date AND (x.end_date IS NULL OR x.end_date >= $on_date))
GROUP BY d.driver_id
ORDER BY водитель'),

(342, 'Закрепление водителей за автомобилями, действующее на указанную дату.', '
SELECT v.registration_number AS гос_номер, c.category_name AS категория,
       trim(coalesce(mk.make_name, '''') || '' '' || coalesce(md.model_name, '''')) AS модель,
       e.full_name AS водитель, a.start_date AS закреплён_с,
       COUNT(*) OVER (PARTITION BY v.vehicle_id) AS водителей_на_ТС
FROM driver_vehicle_assignment a
JOIN driver d ON d.driver_id = a.driver_id
JOIN employee e ON e.employee_id = d.employee_id
JOIN vehicle v ON v.vehicle_id = a.vehicle_id
JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
LEFT JOIN vehicle_make mk ON mk.make_id = v.make_id
LEFT JOIN vehicle_model md ON md.model_id = v.model_id
WHERE a.start_date <= $on_date AND (a.end_date IS NULL OR a.end_date >= $on_date)
ORDER BY гос_номер, водитель'),

(343, 'Пассажирские машины, назначенные на маршруты на указанную дату.', '
SELECT r.route_number AS маршрут, r.route_name AS наименование,
       v.registration_number AS гос_номер, c.category_name AS категория,
       v.passenger_capacity AS вместимость, s.state_name AS состояние,
       a.start_date AS назначен_с,
       COUNT(*) OVER (PARTITION BY r.route_id) AS ТС_на_маршруте
FROM vehicle_route_assignment a
JOIN route r ON r.route_id = a.route_id
JOIN vehicle v ON v.vehicle_id = a.vehicle_id
JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
JOIN vehicle_state s ON s.vehicle_state_id = v.vehicle_state_id
WHERE c.transport_kind = ''пассажирский''
  AND a.start_date <= $on_date AND (a.end_date IS NULL OR a.end_date >= $on_date)
ORDER BY маршрут, гос_номер'),

(344, 'Пробег по категории ТС или конкретной машине за день, месяц или год, содержащий указанную дату.', '
SELECT c.category_name AS категория, v.registration_number AS гос_номер,
       strftime(CASE $grain WHEN ''day'' THEN ''%Y-%m-%d'' WHEN ''month'' THEN ''%Y-%m'' ELSE ''%Y'' END,
                u.record_date) AS период,
       SUM(u.period_mileage) AS пробег_км, COUNT(*) AS записей,
       SUM(SUM(u.period_mileage)) OVER () AS итого_км
FROM vehicle_usage u
JOIN vehicle v ON v.vehicle_id = u.vehicle_id
JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
WHERE strftime(CASE $grain WHEN ''day'' THEN ''%Y-%m-%d'' WHEN ''month'' THEN ''%Y-%m'' ELSE ''%Y'' END, u.record_date)
    = strftime(CASE $grain WHEN ''day'' THEN ''%Y-%m-%d'' WHEN ''month'' THEN ''%Y-%m'' ELSE ''%Y'' END, $on_date)
  AND ($category_id IS NULL OR v.vehicle_category_id = $category_id)
  AND ($vehicle_id IS NULL OR v.vehicle_id = $vehicle_id)
GROUP BY v.vehicle_id
ORDER BY категория, гос_номер'),

(345, 'Число ремонтов и их стоимость по категории, марке или машине за период.', '
SELECT c.category_name AS категория, mk.make_name AS марка, v.registration_number AS гос_номер,
       COUNT(r.repair_id) AS ремонтов, SUM(r.repair_cost) AS стоимость_руб,
       SUM(COUNT(r.repair_id)) OVER () AS всего_ремонтов,
       SUM(SUM(r.repair_cost)) OVER () AS всего_руб
FROM repair r
JOIN vehicle v ON v.vehicle_id = r.vehicle_id
JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
LEFT JOIN vehicle_make mk ON mk.make_id = v.make_id
WHERE r.start_date BETWEEN $date_from AND $date_to
  AND ($category_id IS NULL OR v.vehicle_category_id = $category_id)
  AND ($make_id IS NULL OR v.make_id = $make_id)
  AND ($vehicle_id IS NULL OR v.vehicle_id = $vehicle_id)
GROUP BY v.vehicle_id
ORDER BY категория, марка, гос_номер'),

(346, 'Подчинённость персонала: водители и обслуживающий персонал с бригадами и бригадирами.', '
SELECT f.full_name AS бригадир, b.brigade_name AS бригада, e.full_name AS рабочий,
       ''Водитель'' AS функция
FROM driver d
JOIN employee e ON e.employee_id = d.employee_id
JOIN brigade b ON b.brigade_id = d.brigade_id
LEFT JOIN employee f ON f.employee_id = b.foreman_employee_id
WHERE d.employee_id IS NOT b.foreman_employee_id
UNION ALL
SELECT f.full_name, b.brigade_name, e.full_name, coalesce(sp.specialty_name, ''Обслуживающий персонал'')
FROM maintenance_staff m
JOIN employee e ON e.employee_id = m.employee_id
JOIN brigade b ON b.brigade_id = m.brigade_id
LEFT JOIN employee f ON f.employee_id = b.foreman_employee_id
LEFT JOIN specialty_ref sp ON sp.specialty_id = m.specialty_id
WHERE m.employee_id IS NOT b.foreman_employee_id
ORDER BY бригадир, бригада, рабочий'),

(347, 'Гаражное хозяйство в целом и по категориям транспорта: число машин и их состояние.', '
SELECT g.garage_name AS гараж,
       trim(coalesce(st.street_type || '' '' || st.street_name, '''') || coalesce('', '' || g.house, '''')) AS адрес,
       mg.full_name AS начальник, c.category_name AS категория_ТС,
       COUNT(v.vehicle_id) AS машин,
       coalesce(SUM(s.state_name = ''исправен''), 0) AS исправных,
       coalesce(SUM(s.state_name IN (''в ремонте'', ''неисправен'')), 0) AS в_ремонте_или_неисправных,
       SUM(COUNT(v.vehicle_id)) OVER () AS всего_машин
FROM garage g
LEFT JOIN street st ON st.street_id = g.street_id
LEFT JOIN employee mg ON mg.employee_id = g.manager_employee_id
LEFT JOIN vehicle v ON v.garage_id = g.garage_id AND v.writeoff_date IS NULL
LEFT JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
LEFT JOIN vehicle_state s ON s.vehicle_state_id = v.vehicle_state_id
WHERE $category_id IS NULL OR v.vehicle_category_id = $category_id
GROUP BY g.garage_id, c.vehicle_category_id
ORDER BY гараж, категория_ТС'),

(348, 'Грузоперевозки, выполненные указанной автомашиной за период.', '
SELECT t.transport_date AS дата_рейса, v.registration_number AS гос_номер,
       cg.cargo_type_name AS тип_груза, t.cargo_volume AS объём, u.symbol AS ед_изм,
       trim(coalesce(os.street_type || '' '' || os.street_name, '''') || coalesce('', '' || t.origin_house, '''')) AS откуда,
       trim(coalesce(ds.street_type || '' '' || ds.street_name, '''') || coalesce('', '' || t.destination_house, '''')) AS куда,
       COUNT(*) OVER () AS рейсов_всего,
       SUM(t.cargo_volume) OVER (PARTITION BY t.volume_unit_id) AS итого_объём
FROM cargo_transport t
JOIN vehicle v ON v.vehicle_id = t.vehicle_id
LEFT JOIN cargo_type cg ON cg.cargo_type_id = v.cargo_type_id
LEFT JOIN unit_ref u ON u.unit_id = t.volume_unit_id
LEFT JOIN street os ON os.street_id = t.origin_street_id
LEFT JOIN street ds ON ds.street_id = t.destination_street_id
WHERE t.vehicle_id = $vehicle_id AND t.transport_date BETWEEN $date_from AND $date_to
ORDER BY дата_рейса'),

(349, 'Число узлов и агрегатов, использованных при ремонте, по категории, марке или машине за период.', '
SELECT c.category_name AS категория, mk.make_name AS марка, v.registration_number AS гос_номер,
       nt.node_type_name AS тип_узла, n.node_name AS узел, o.operation_name AS операция,
       SUM(ru.quantity) AS количество, u.symbol AS ед_изм,
       SUM(SUM(ru.quantity)) OVER () AS всего_единиц
FROM repair_node_usage ru
JOIN repair r ON r.repair_id = ru.repair_id
JOIN vehicle v ON v.vehicle_id = r.vehicle_id
JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
LEFT JOIN vehicle_make mk ON mk.make_id = v.make_id
JOIN vehicle_node n ON n.node_id = ru.node_id
LEFT JOIN node_type nt ON nt.node_type_id = n.node_type_id
LEFT JOIN operation_type o ON o.operation_type_id = ru.operation_type_id
LEFT JOIN unit_ref u ON u.unit_id = ru.unit_id
WHERE r.start_date BETWEEN $date_from AND $date_to
  AND ($node_type_id IS NULL OR n.node_type_id = $node_type_id)
  AND ($category_id IS NULL OR v.vehicle_category_id = $category_id)
  AND ($make_id IS NULL OR v.make_id = $make_id)
  AND ($vehicle_id IS NULL OR v.vehicle_id = $vehicle_id)
GROUP BY v.vehicle_id, n.node_id, o.operation_type_id, u.unit_id
ORDER BY категория, гос_номер, узел'),

(350, 'Поступившая и списанная автотехника за период.', '
SELECT движение, дата, гос_номер, категория, модель, инв_номер,
       COUNT(*) OVER (PARTITION BY движение) AS итого_по_виду
FROM (
  SELECT ''Поступление'' AS движение, v.received_date AS дата, v.registration_number AS гос_номер,
         c.category_name AS категория,
         trim(coalesce(mk.make_name, '''') || '' '' || coalesce(md.model_name, '''')) AS модель,
         v.inventory_number AS инв_номер
  FROM vehicle v
  JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
  LEFT JOIN vehicle_make mk ON mk.make_id = v.make_id
  LEFT JOIN vehicle_model md ON md.model_id = v.model_id
  WHERE v.received_date BETWEEN $date_from AND $date_to
  UNION ALL
  SELECT ''Списание'', v.writeoff_date, v.registration_number, c.category_name,
         trim(coalesce(mk.make_name, '''') || '' '' || coalesce(md.model_name, '''')), v.inventory_number
  FROM vehicle v
  JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
  LEFT JOIN vehicle_make mk ON mk.make_id = v.make_id
  LEFT JOIN vehicle_model md ON md.model_id = v.model_id
  WHERE v.writeoff_date BETWEEN $date_from AND $date_to
)
ORDER BY движение, дата, гос_номер'),

(351, 'Состав подчинённых указанного бригадира.', '
SELECT бригада, сотрудник, функция, COUNT(*) OVER () AS всего_подчинённых
FROM (
  SELECT b.brigade_name AS бригада, e.full_name AS сотрудник, ''Водитель'' AS функция
  FROM brigade b
  JOIN driver d ON d.brigade_id = b.brigade_id
  JOIN employee e ON e.employee_id = d.employee_id
  WHERE b.foreman_employee_id = $foreman_id AND d.employee_id <> $foreman_id
  UNION ALL
  SELECT b.brigade_name, e.full_name, coalesce(sp.specialty_name, ''Обслуживающий персонал'')
  FROM brigade b
  JOIN maintenance_staff m ON m.brigade_id = b.brigade_id
  JOIN employee e ON e.employee_id = m.employee_id
  LEFT JOIN specialty_ref sp ON sp.specialty_id = m.specialty_id
  WHERE b.foreman_employee_id = $foreman_id AND m.employee_id <> $foreman_id
)
ORDER BY бригада, сотрудник'),

(352, 'Работы указанного специалиста за период в целом и по конкретной автомашине.', '
SELECT r.start_date AS начало_ремонта, v.registration_number AS гос_номер,
       wt.work_type_name AS работа, wp.work_volume AS объём, uv.symbol AS ед_объёма,
       wp.hours_spent AS время, ut.symbol AS ед_времени,
       COUNT(*) OVER (PARTITION BY v.vehicle_id) AS работ_по_ТС,
       COUNT(*) OVER () AS работ_всего,
       SUM(wp.hours_spent) OVER () AS часов_всего
FROM work_performance wp
JOIN repair r ON r.repair_id = wp.repair_id
JOIN vehicle v ON v.vehicle_id = r.vehicle_id
LEFT JOIN work_type wt ON wt.work_type_id = wp.work_type_id
LEFT JOIN unit_ref uv ON uv.unit_id = wp.volume_unit_id
LEFT JOIN unit_ref ut ON ut.unit_id = wp.time_unit_id
WHERE wp.staff_id = $staff_id
  AND r.start_date BETWEEN $date_from AND $date_to
  AND ($vehicle_id IS NULL OR r.vehicle_id = $vehicle_id)
ORDER BY начало_ремонта, гос_номер');

-- Списки выбора параметров. Первый столбец — значение, второй — подпись.
INSERT INTO report_parameter(menu_id, position, name, caption, kind, source, default_value, required) VALUES
(341, 1, 'on_date', 'На дату', 'date', NULL, 'today', 1),
(341, 2, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT v.vehicle_id, v.registration_number || '' — '' || c.category_name FROM vehicle v JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id ORDER BY 2', NULL, 0),
(342, 1, 'on_date', 'На дату', 'date', NULL, 'today', 1),
(343, 1, 'on_date', 'На дату', 'date', NULL, 'today', 1),
(344, 1, 'grain', 'Период', 'choice', 'day=День|month=Месяц|year=Год', 'month', 1),
(344, 2, 'on_date', 'Дата в периоде', 'date', NULL, '2026-10-31', 1),
(344, 3, 'category_id', 'Категория ТС', 'lookup',
 'SELECT vehicle_category_id, category_name FROM vehicle_category ORDER BY 2', NULL, 0),
(344, 4, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT vehicle_id, registration_number FROM vehicle ORDER BY 2', NULL, 0),
(345, 1, 'date_from', 'С', 'date', NULL, '2026-01-01', 1),
(345, 2, 'date_to', 'По', 'date', NULL, 'today', 1),
(345, 3, 'category_id', 'Категория ТС', 'lookup',
 'SELECT vehicle_category_id, category_name FROM vehicle_category ORDER BY 2', NULL, 0),
(345, 4, 'make_id', 'Марка', 'lookup', 'SELECT make_id, make_name FROM vehicle_make ORDER BY 2', NULL, 0),
(345, 5, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT vehicle_id, registration_number FROM vehicle ORDER BY 2', NULL, 0),
(347, 1, 'category_id', 'Категория ТС', 'lookup',
 'SELECT vehicle_category_id, category_name FROM vehicle_category ORDER BY 2', NULL, 0),
(348, 1, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT v.vehicle_id, v.registration_number FROM vehicle v JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id WHERE c.transport_kind = ''грузовой'' ORDER BY 2', NULL, 1),
(348, 2, 'date_from', 'С', 'date', NULL, '2026-01-01', 1),
(348, 3, 'date_to', 'По', 'date', NULL, 'today', 1),
(349, 1, 'date_from', 'С', 'date', NULL, '2026-01-01', 1),
(349, 2, 'date_to', 'По', 'date', NULL, 'today', 1),
(349, 3, 'node_type_id', 'Тип узла', 'lookup', 'SELECT node_type_id, node_type_name FROM node_type ORDER BY 2', NULL, 0),
(349, 4, 'category_id', 'Категория ТС', 'lookup',
 'SELECT vehicle_category_id, category_name FROM vehicle_category ORDER BY 2', NULL, 0),
(349, 5, 'make_id', 'Марка', 'lookup', 'SELECT make_id, make_name FROM vehicle_make ORDER BY 2', NULL, 0),
(349, 6, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT vehicle_id, registration_number FROM vehicle ORDER BY 2', NULL, 0),
(350, 1, 'date_from', 'С', 'date', NULL, '2025-01-01', 1),
(350, 2, 'date_to', 'По', 'date', NULL, 'today', 1),
(351, 1, 'foreman_id', 'Бригадир', 'lookup',
 'SELECT e.employee_id, e.full_name || '' — '' || group_concat(b.brigade_name, '', '') FROM brigade b JOIN employee e ON e.employee_id = b.foreman_employee_id GROUP BY e.employee_id ORDER BY 2', NULL, 1),
(352, 1, 'staff_id', 'Специалист', 'lookup',
 'SELECT m.staff_id, e.full_name || coalesce('' — '' || sp.specialty_name, '''') FROM maintenance_staff m JOIN employee e ON e.employee_id = m.employee_id LEFT JOIN specialty_ref sp ON sp.specialty_id = m.specialty_id ORDER BY 2', NULL, 1),
(352, 2, 'date_from', 'С', 'date', NULL, '2021-01-01', 1),
(352, 3, 'date_to', 'По', 'date', NULL, 'today', 1),
(352, 4, 'vehicle_id', 'Автомашина', 'lookup',
 'SELECT vehicle_id, registration_number FROM vehicle ORDER BY 2', NULL, 0);

-- Права на запросы по заданию соответствуют обязанностям ролей.
INSERT INTO user_right(user_id, menu_id, r, w, e, d)
SELECT u.user_id, q.menu_id, 1, 0, 0, 0
FROM app_user u JOIN (
  SELECT 'ivanov' AS login, menu_id FROM menu WHERE parent_id = 340
  UNION ALL SELECT 'petrova', 346 UNION ALL SELECT 'petrova', 351
  UNION ALL SELECT 'smirnov', 341 UNION ALL SELECT 'smirnov', 342
  UNION ALL SELECT 'smirnov', 343 UNION ALL SELECT 'smirnov', 344
  UNION ALL SELECT 'kuznetsova', 341 UNION ALL SELECT 'kuznetsova', 342
  UNION ALL SELECT 'kuznetsova', 344 UNION ALL SELECT 'kuznetsova', 348
  UNION ALL SELECT 'volkov', 344 UNION ALL SELECT 'volkov', 345 UNION ALL SELECT 'volkov', 347
  UNION ALL SELECT 'volkov', 349 UNION ALL SELECT 'volkov', 350
  UNION ALL SELECT 'sokolov', 346 UNION ALL SELECT 'sokolov', 349
  UNION ALL SELECT 'sokolov', 351 UNION ALL SELECT 'sokolov', 352
) q ON q.login = u.login;

INSERT INTO user_right(user_id, menu_id, r, w, e, d)
SELECT u.user_id, m.menu_id, 1, 1, 1, 1
FROM app_user u CROSS JOIN menu m
WHERE u.login = 'admin' AND m.parent_id = 340;

COMMIT;
