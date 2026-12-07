-- ЛР6: пользователи, меню и права доступа по пунктам меню.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TABLE app_user (
  user_id       INTEGER PRIMARY KEY,
  login         TEXT NOT NULL UNIQUE,
  employee_id   INTEGER NOT NULL UNIQUE REFERENCES employee(employee_id),
  password_hash TEXT NOT NULL CHECK (length(password_hash) = 64),
  password_salt TEXT NOT NULL CHECK (length(password_salt) = 32),
  is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE menu (
  menu_id       INTEGER PRIMARY KEY,
  parent_id     INTEGER REFERENCES menu(menu_id),
  item_name     TEXT NOT NULL,
  dll_name      TEXT,
  function_name TEXT,
  display_order INTEGER NOT NULL CHECK (display_order >= 0),
  source_name   TEXT,
  UNIQUE (parent_id, display_order),
  CHECK ((dll_name IS NULL) = (function_name IS NULL)),
  CHECK (source_name IS NULL OR dll_name IS NOT NULL),
  CHECK ((menu_id = 0 AND parent_id IS NULL AND dll_name IS NULL)
      OR (menu_id > 0 AND parent_id IS NOT NULL AND parent_id <> menu_id))
);

CREATE TABLE user_right (
  user_id INTEGER NOT NULL REFERENCES app_user(user_id) ON DELETE CASCADE,
  menu_id INTEGER NOT NULL REFERENCES menu(menu_id) ON DELETE CASCADE,
  r INTEGER NOT NULL CHECK (r IN (0, 1)),
  w INTEGER NOT NULL CHECK (w IN (0, 1)),
  e INTEGER NOT NULL CHECK (e IN (0, 1)),
  d INTEGER NOT NULL CHECK (d IN (0, 1)),
  PRIMARY KEY (user_id, menu_id),
  CHECK (r = 1 OR w + e + d = 0)
);

CREATE TRIGGER trg_user_right_leaf_insert BEFORE INSERT ON user_right
WHEN (SELECT dll_name IS NULL FROM menu WHERE menu_id = NEW.menu_id)
BEGIN
  SELECT RAISE(ABORT, 'Права выдаются на конечный пункт меню');
END;

CREATE TRIGGER trg_user_right_leaf_update BEFORE UPDATE OF menu_id ON user_right
WHEN (SELECT dll_name IS NULL FROM menu WHERE menu_id = NEW.menu_id)
BEGIN
  SELECT RAISE(ABORT, 'Права выдаются на конечный пункт меню');
END;

-- PBKDF2-HMAC-SHA256, 210 000 итераций, уникальная соль для каждого логина.
INSERT INTO app_user(user_id, login, employee_id, password_hash, password_salt) VALUES
  (1, 'ivanov', 1, '17ce299ce5b8a80e3dc3e7d827d771bcbdc91204ad9fb65c1c551c53a90237f7', 'a37bc436dd921775d812d864d38fd76a'),
  (2, 'petrova', 2, 'c6cbcbf5ddd45d9e6d12f276be62cbb23d9025db51f5e67e7659b48647504fe1', '97c1adea9c9db79efc1e66c98c8437d0'),
  (3, 'smirnov', 3, '95b9cf98f1f68de19d805bbd77732663de4eb544aca888421f923ed2fb479d97', 'ee4563224f3c89379d3bed573c35baf9'),
  (4, 'kuznetsova', 4, '372c6d647f3511fb3548e8764ffc5839b78401136e0986feecfd370a3ca5a3b5', '17bc72b74df25ad74698f4e9c52035d3'),
  (5, 'volkov', 5, '76bb2276fb93729f1bd7f07b6161ac620800e4555124f4aef1c2f5aee6d23d27', '9d27ec823e8fb2fc4d94bc9ef196f6c7'),
  (6, 'sokolov', 6, '858318460d18588f1d687cde7c897d77f020da8ae51a9366096bd2bd071849d7', '603947b434f6b4b66ba50a19567ed28a');

INSERT INTO menu(menu_id, parent_id, item_name, dll_name, function_name, display_order, source_name) VALUES
  (0, NULL, 'Служебный корень', NULL, NULL, 0, NULL),
  (100, 0, 'Справочники', NULL, NULL, 1, NULL),
  (13, 100, 'Должности', 'MotorDepot.References.dll', 'OpenCatalog', 1, 'position_ref'),
  (14, 100, 'Подразделения', 'MotorDepot.References.dll', 'OpenCatalog', 2, 'department'),
  (22, 100, 'Модели ТС', 'MotorDepot.References.dll', 'OpenCatalog', 3, 'vehicle_model'),
  (23, 100, 'Гаражи', 'MotorDepot.References.dll', 'OpenCatalog', 4, 'garage'),
  (31, 100, 'Маршруты', 'MotorDepot.References.dll', 'OpenCatalog', 5, 'route'),
  (101, 100, 'Марки ТС', 'MotorDepot.References.dll', 'OpenCatalog', 6, 'vehicle_make'),
  (102, 100, 'Категории ТС', 'MotorDepot.References.dll', 'OpenCatalog', 7, 'vehicle_category'),
  (103, 100, 'Состояния ТС', 'MotorDepot.References.dll', 'OpenCatalog', 8, 'vehicle_state'),
  (104, 100, 'Типы грузов', 'MotorDepot.References.dll', 'OpenCatalog', 9, 'cargo_type'),
  (105, 100, 'Бригады', 'MotorDepot.References.dll', 'OpenCatalog', 10, 'brigade'),
  (106, 100, 'Виды работ', 'MotorDepot.References.dll', 'OpenCatalog', 11, 'work_type'),
  (107, 100, 'Типы узлов', 'MotorDepot.References.dll', 'OpenCatalog', 12, 'node_type'),
  (108, 100, 'Единицы измерения', 'MotorDepot.References.dll', 'OpenCatalog', 13, 'unit_ref'),
  (109, 100, 'Улицы', 'MotorDepot.References.dll', 'OpenCatalog', 14, 'street'),
  (110, 100, 'Профессии', 'MotorDepot.References.dll', 'OpenCatalog', 15, 'profession_ref'),
  (111, 100, 'Специальности', 'MotorDepot.References.dll', 'OpenCatalog', 16, 'specialty_ref'),
  (112, 100, 'Квалификации', 'MotorDepot.References.dll', 'OpenCatalog', 17, 'qualification_ref'),
  (113, 100, 'Кадровые мероприятия (виды)', 'MotorDepot.References.dll', 'OpenCatalog', 18, 'personnel_event_type'),
  (114, 100, 'Кадровые документы (виды)', 'MotorDepot.References.dll', 'OpenCatalog', 19, 'personnel_document_type'),
  (115, 100, 'Причины увольнения', 'MotorDepot.References.dll', 'OpenCatalog', 20, 'termination_reason'),
  (116, 100, 'Категории водительских прав', 'MotorDepot.References.dll', 'OpenCatalog', 21, 'driver_license_category'),
  (117, 100, 'Операции с узлами', 'MotorDepot.References.dll', 'OpenCatalog', 22, 'operation_type'),
  (200, 0, 'Операции', NULL, NULL, 2, NULL),
  (11, 200, 'Сотрудники', 'MotorDepot.Operations.dll', 'OpenRegister', 1, 'employee'),
  (12, 200, 'Трудовые книжки', 'MotorDepot.Operations.dll', 'OpenRegister', 2, 'work_book'),
  (21, 200, 'Подвижной состав', 'MotorDepot.Operations.dll', 'OpenRegister', 3, 'vehicle'),
  (32, 200, 'Назначения на маршруты', 'MotorDepot.Operations.dll', 'OpenRegister', 4, 'vehicle_route_assignment'),
  (33, 200, 'Пассажиропоток', 'MotorDepot.Operations.dll', 'OpenRegister', 5, 'passenger_flow'),
  (34, 200, 'Грузоперевозки', 'MotorDepot.Operations.dll', 'OpenRegister', 6, 'cargo_transport'),
  (41, 200, 'Ремонты', 'MotorDepot.Operations.dll', 'OpenRegister', 7, 'repair'),
  (42, 200, 'Выполненные работы', 'MotorDepot.Operations.dll', 'OpenRegister', 8, 'work_performance'),
  (43, 200, 'Обслуживающий персонал', 'MotorDepot.Operations.dll', 'OpenRegister', 9, 'maintenance_staff'),
  (201, 200, 'Водители', 'MotorDepot.Operations.dll', 'OpenRegister', 10, 'driver'),
  (202, 200, 'Закрепление водителей за ТС', 'MotorDepot.Operations.dll', 'OpenRegister', 11, 'driver_vehicle_assignment'),
  (203, 200, 'Эксплуатация ТС', 'MotorDepot.Operations.dll', 'OpenRegister', 12, 'vehicle_usage'),
  (204, 200, 'Узлы транспорта', 'MotorDepot.Operations.dll', 'OpenRegister', 13, 'vehicle_node'),
  (205, 200, 'Использование узлов при ремонте', 'MotorDepot.Operations.dll', 'OpenRegister', 14, 'repair_node_usage'),
  (206, 200, 'Кадровые события', 'MotorDepot.Operations.dll', 'OpenRegister', 15, 'personnel_event'),
  (300, 0, 'Документы', NULL, NULL, 3, NULL),
  (301, 300, 'Исправные автобусы и их маршруты', 'MotorDepot.Documents.dll', 'ShowReport', 1, 'lr6_report_01'),
  (302, 300, 'Исправные автобусы без водителя', 'MotorDepot.Documents.dll', 'ShowReport', 2, 'lr6_report_02'),
  (303, 300, 'Пассажирский транспорт по гаражам', 'MotorDepot.Documents.dll', 'ShowReport', 3, 'lr6_report_03'),
  (304, 300, 'Загрузка маршрутов за октябрь 2026', 'MotorDepot.Documents.dll', 'ShowReport', 4, 'lr6_report_04'),
  (306, 300, 'Затраты на ремонт по категориям ТС', 'MotorDepot.Documents.dll', 'ShowReport', 5, 'lr6_report_06'),
  (307, 300, 'Место ТС по затратам на ремонт', 'MotorDepot.Documents.dll', 'ShowReport', 6, 'lr6_report_07'),
  (308, 300, 'ТС с затратами на ремонт выше средних', 'MotorDepot.Documents.dll', 'ShowReport', 7, 'lr6_report_08'),
  (309, 300, 'Пробег и интенсивность эксплуатации', 'MotorDepot.Documents.dll', 'ShowReport', 8, 'lr6_report_09'),
  (310, 300, 'Работа ремонтных бригад', 'MotorDepot.Documents.dll', 'ShowReport', 9, 'lr6_report_10'),
  (311, 300, 'Замена и ремонт узлов', 'MotorDepot.Documents.dll', 'ShowReport', 10, 'lr6_report_11'),
  (312, 300, 'Грузоперевозки по типам груза', 'MotorDepot.Documents.dll', 'ShowReport', 11, 'lr6_report_12'),
  (313, 300, 'Численность по подразделениям', 'MotorDepot.Documents.dll', 'ShowReport', 12, 'lr6_report_13'),
  (314, 300, 'Водители и закреплённые автомобили', 'MotorDepot.Documents.dll', 'ShowReport', 13, 'lr6_report_14'),
  (315, 300, 'Поступление и списание транспорта', 'MotorDepot.Documents.dll', 'ShowReport', 14, 'lr6_report_15'),
  (400, 0, 'Разное', NULL, NULL, 4, NULL),
  (401, 400, 'Настройка', 'MotorDepot.Settings.dll', 'OpenSettings', 1, NULL),
  (402, 400, 'Сменить пароль', 'MotorDepot.Settings.dll', 'ChangePassword', 2, NULL),
  (500, 0, 'Справка', NULL, NULL, 5, NULL),
  (501, 500, 'Содержание', 'MotorDepot.Help.dll', 'ShowContents', 1, NULL),
  (502, 500, 'О программе', 'MotorDepot.Help.dll', 'ShowAbout', 2, NULL);

-- Одна строка на пару «пользователь — команда». Отсутствие строки означает запрет.
-- R — чтение/открытие, W — добавление, E — редактирование, D — удаление.
INSERT INTO user_right(user_id, menu_id, r, w, e, d) VALUES
  (1, 11, 1, 0, 0, 0),
  (1, 12, 1, 0, 0, 0),
  (1, 13, 1, 0, 0, 0),
  (1, 14, 1, 0, 0, 0),
  (1, 21, 1, 1, 1, 1),
  (1, 22, 1, 1, 1, 1),
  (1, 23, 1, 1, 1, 1),
  (1, 31, 1, 1, 1, 1),
  (1, 32, 1, 1, 1, 1),
  (1, 33, 1, 1, 1, 1),
  (1, 34, 1, 1, 1, 1),
  (1, 41, 1, 0, 0, 0),
  (1, 42, 1, 0, 0, 0),
  (1, 43, 1, 0, 0, 0),
  (1, 101, 1, 1, 1, 1),
  (1, 102, 1, 1, 1, 1),
  (1, 103, 1, 1, 1, 1),
  (1, 104, 1, 1, 1, 1),
  (1, 105, 1, 0, 0, 0),
  (1, 106, 1, 0, 0, 0),
  (1, 107, 1, 0, 0, 0),
  (1, 108, 1, 0, 0, 0),
  (1, 109, 1, 0, 0, 0),
  (1, 110, 1, 0, 0, 0),
  (1, 111, 1, 0, 0, 0),
  (1, 112, 1, 0, 0, 0),
  (1, 113, 1, 0, 0, 0),
  (1, 114, 1, 0, 0, 0),
  (1, 115, 1, 0, 0, 0),
  (1, 116, 1, 0, 0, 0),
  (1, 117, 1, 0, 0, 0),
  (1, 201, 1, 0, 0, 0),
  (1, 202, 1, 1, 1, 1),
  (1, 203, 1, 1, 1, 1),
  (1, 204, 1, 0, 0, 0),
  (1, 205, 1, 0, 0, 0),
  (1, 206, 1, 0, 0, 0),
  (1, 301, 1, 0, 0, 0),
  (1, 302, 1, 0, 0, 0),
  (1, 303, 1, 0, 0, 0),
  (1, 304, 1, 0, 0, 0),
  (1, 306, 1, 0, 0, 0),
  (1, 307, 1, 0, 0, 0),
  (1, 308, 1, 0, 0, 0),
  (1, 309, 1, 0, 0, 0),
  (1, 310, 1, 0, 0, 0),
  (1, 311, 1, 0, 0, 0),
  (1, 312, 1, 0, 0, 0),
  (1, 313, 1, 0, 0, 0),
  (1, 314, 1, 0, 0, 0),
  (1, 315, 1, 0, 0, 0),
  (1, 401, 1, 0, 0, 0),
  (1, 402, 1, 0, 0, 0),
  (1, 501, 1, 0, 0, 0),
  (1, 502, 1, 0, 0, 0),
  (2, 11, 1, 1, 1, 0),
  (2, 12, 1, 1, 1, 0),
  (2, 13, 1, 0, 0, 0),
  (2, 14, 1, 0, 0, 0),
  (2, 105, 1, 0, 0, 0),
  (2, 109, 1, 0, 0, 0),
  (2, 110, 1, 0, 0, 0),
  (2, 111, 1, 0, 0, 0),
  (2, 112, 1, 0, 0, 0),
  (2, 113, 1, 0, 0, 0),
  (2, 114, 1, 0, 0, 0),
  (2, 115, 1, 0, 0, 0),
  (2, 116, 1, 0, 0, 0),
  (2, 201, 1, 0, 0, 0),
  (2, 206, 1, 1, 1, 0),
  (2, 313, 1, 0, 0, 0),
  (2, 401, 1, 0, 0, 0),
  (2, 402, 1, 0, 0, 0),
  (2, 501, 1, 0, 0, 0),
  (2, 502, 1, 0, 0, 0),
  (3, 21, 1, 0, 0, 0),
  (3, 31, 1, 0, 0, 0),
  (3, 32, 1, 1, 1, 1),
  (3, 33, 1, 1, 1, 0),
  (3, 102, 1, 0, 0, 0),
  (3, 108, 1, 0, 0, 0),
  (3, 116, 1, 0, 0, 0),
  (3, 201, 1, 0, 0, 0),
  (3, 202, 1, 0, 0, 0),
  (3, 301, 1, 0, 0, 0),
  (3, 302, 1, 0, 0, 0),
  (3, 303, 1, 0, 0, 0),
  (3, 304, 1, 0, 0, 0),
  (3, 314, 1, 0, 0, 0),
  (3, 401, 1, 0, 0, 0),
  (3, 402, 1, 0, 0, 0),
  (3, 501, 1, 0, 0, 0),
  (3, 502, 1, 0, 0, 0),
  (4, 21, 1, 0, 0, 0),
  (4, 22, 1, 0, 0, 0),
  (4, 23, 1, 0, 0, 0),
  (4, 34, 1, 1, 1, 1),
  (4, 101, 1, 0, 0, 0),
  (4, 102, 1, 0, 0, 0),
  (4, 104, 1, 0, 0, 0),
  (4, 108, 1, 0, 0, 0),
  (4, 116, 1, 0, 0, 0),
  (4, 201, 1, 0, 0, 0),
  (4, 202, 1, 0, 0, 0),
  (4, 312, 1, 0, 0, 0),
  (4, 314, 1, 0, 0, 0),
  (4, 401, 1, 0, 0, 0),
  (4, 402, 1, 0, 0, 0),
  (4, 501, 1, 0, 0, 0),
  (4, 502, 1, 0, 0, 0),
  (5, 21, 1, 0, 1, 0),
  (5, 23, 1, 1, 1, 0),
  (5, 41, 1, 1, 1, 0),
  (5, 43, 1, 0, 0, 0),
  (5, 101, 1, 0, 0, 0),
  (5, 102, 1, 0, 0, 0),
  (5, 103, 1, 0, 0, 0),
  (5, 105, 1, 0, 0, 0),
  (5, 106, 1, 0, 0, 0),
  (5, 107, 1, 0, 0, 0),
  (5, 108, 1, 0, 0, 0),
  (5, 109, 1, 0, 0, 0),
  (5, 117, 1, 0, 0, 0),
  (5, 203, 1, 1, 1, 0),
  (5, 204, 1, 1, 1, 0),
  (5, 205, 1, 1, 1, 0),
  (5, 303, 1, 0, 0, 0),
  (5, 306, 1, 0, 0, 0),
  (5, 307, 1, 0, 0, 0),
  (5, 308, 1, 0, 0, 0),
  (5, 309, 1, 0, 0, 0),
  (5, 310, 1, 0, 0, 0),
  (5, 311, 1, 0, 0, 0),
  (5, 315, 1, 0, 0, 0),
  (5, 401, 1, 0, 0, 0),
  (5, 402, 1, 0, 0, 0),
  (5, 501, 1, 0, 0, 0),
  (5, 502, 1, 0, 0, 0),
  (6, 23, 1, 0, 1, 0),
  (6, 41, 1, 0, 0, 0),
  (6, 42, 1, 1, 1, 1),
  (6, 43, 1, 1, 1, 0),
  (6, 105, 1, 0, 0, 0),
  (6, 106, 1, 0, 0, 0),
  (6, 107, 1, 0, 0, 0),
  (6, 108, 1, 0, 0, 0),
  (6, 117, 1, 0, 0, 0),
  (6, 203, 1, 0, 0, 0),
  (6, 204, 1, 0, 0, 0),
  (6, 205, 1, 1, 1, 0),
  (6, 303, 1, 0, 0, 0),
  (6, 306, 1, 0, 0, 0),
  (6, 307, 1, 0, 0, 0),
  (6, 309, 1, 0, 0, 0),
  (6, 310, 1, 0, 0, 0),
  (6, 311, 1, 0, 0, 0),
  (6, 315, 1, 0, 0, 0),
  (6, 401, 1, 0, 0, 0),
  (6, 402, 1, 0, 0, 0),
  (6, 501, 1, 0, 0, 0),
  (6, 502, 1, 0, 0, 0);

CREATE VIEW v_user_rights AS
SELECT u.login, m.menu_id, m.item_name, r.r, r.w, r.e, r.d
FROM user_right r JOIN app_user u USING (user_id) JOIN menu m USING (menu_id)
WHERE u.is_active = 1
ORDER BY u.user_id, m.menu_id;

-- Доступные команды и их родительские разделы для построения меню.
CREATE VIEW v_user_menu AS
WITH RECURSIVE visible(user_id, menu_id) AS (
  SELECT r.user_id, r.menu_id
  FROM user_right r JOIN app_user u USING (user_id) JOIN menu m USING (menu_id)
  WHERE u.is_active = 1 AND r.r = 1 AND m.dll_name IS NOT NULL
  UNION
  SELECT v.user_id, m.parent_id
  FROM visible v JOIN menu m ON m.menu_id = v.menu_id
  WHERE m.parent_id > 0
)
SELECT u.login, m.menu_id, m.parent_id, m.item_name, m.dll_name,
       m.function_name, m.display_order, m.source_name
FROM visible v JOIN app_user u USING (user_id) JOIN menu m USING (menu_id);

COMMIT;

.headers on
.mode box
SELECT u.login, count(r.menu_id) AS readable_items
FROM app_user u LEFT JOIN user_right r ON r.user_id = u.user_id AND r.r = 1
GROUP BY u.user_id ORDER BY u.user_id;
