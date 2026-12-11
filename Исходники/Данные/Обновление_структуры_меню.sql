-- Выполнять для закрытого приложения после резервного копирования базы.
PRAGMA foreign_keys = OFF;
BEGIN IMMEDIATE;

DROP VIEW v_user_menu;

CREATE TABLE menu_new (
  menu_id       INTEGER PRIMARY KEY,
  parent_id     INTEGER REFERENCES menu(menu_id),
  item_name     TEXT NOT NULL,
  dll_name      TEXT,
  function_name TEXT,
  display_order INTEGER NOT NULL CHECK (display_order >= 0),
  UNIQUE (parent_id, display_order),
  CHECK ((dll_name IS NULL) = (function_name IS NULL)),
  CHECK ((menu_id = 0 AND parent_id IS NULL AND dll_name IS NULL)
      OR (menu_id > 0 AND parent_id IS NOT NULL AND parent_id <> menu_id))
);

INSERT INTO menu_new(menu_id, parent_id, item_name, dll_name, function_name, display_order)
SELECT menu_id, parent_id, item_name, dll_name, function_name, display_order FROM menu;

DROP TABLE menu;
ALTER TABLE menu_new RENAME TO menu;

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
       m.function_name, m.display_order
FROM visible v JOIN app_user u USING (user_id) JOIN menu m USING (menu_id);

CREATE TEMP TABLE check_menu_migration (violations INTEGER CHECK (violations = 0));
INSERT OR ROLLBACK INTO check_menu_migration
SELECT count(*) FROM pragma_foreign_key_check;
DROP TABLE check_menu_migration;

COMMIT;
PRAGMA foreign_keys = ON;
