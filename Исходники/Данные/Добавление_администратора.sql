-- Добавление учебной учётной записи администратора.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

INSERT INTO employee (full_name)
SELECT 'Администратор системы'
WHERE NOT EXISTS (SELECT 1 FROM app_user WHERE login = 'admin');

INSERT INTO app_user (login, employee_id, password_hash, password_salt)
SELECT 'admin', last_insert_rowid(), '6cfe8bb88b3eaf4705107029ae4a4716bed7e787ded654cf5e35e7e00ae4730e', '7418b50a1bf72162552f7b513a33b486'
WHERE NOT EXISTS (SELECT 1 FROM app_user WHERE login = 'admin');

INSERT INTO user_right (user_id, menu_id, r, w, e, d)
SELECT u.user_id, m.menu_id, 1, 1, 1, 1
FROM app_user AS u CROSS JOIN menu AS m
WHERE u.login = 'admin' AND m.dll_name IS NOT NULL
ON CONFLICT (user_id, menu_id) DO UPDATE SET r = 1, w = 1, e = 1, d = 1;

COMMIT;
