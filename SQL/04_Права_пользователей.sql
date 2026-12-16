-- Пункт «Права пользователей» в разделе «Разное»: администратор настраивает
-- права R/W/E/D других пользователей на пункты меню.
-- Выполнять на рабочей базе после 01_Структура.sql и заполнения данными.
-- Программа выполняет сценарий сама, если в меню ещё нет пункта 403.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

INSERT INTO menu(menu_id, parent_id, item_name, dll_name, function_name, display_order)
SELECT 403, 400, 'Права пользователей', 'MotorDepot.Settings.dll', 'ManageRights', 3
WHERE NOT EXISTS (SELECT 1 FROM menu WHERE menu_id = 403);

-- Пункт доступен только администратору: чтение — просмотр прав, изменение — их сохранение.
INSERT INTO user_right(user_id, menu_id, r, w, e, d)
SELECT user_id, 403, 1, 1, 1, 1 FROM app_user WHERE login = 'admin'
ON CONFLICT (user_id, menu_id) DO UPDATE SET r = 1, w = 1, e = 1, d = 1;

COMMIT;
