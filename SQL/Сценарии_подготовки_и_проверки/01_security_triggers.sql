-- ЛР6: таблицы аудита и триггеры автоматической регистрации изменений.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS vehicle_state_audit (
  audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle_id INTEGER NOT NULL,
  old_state_id INTEGER,
  new_state_id INTEGER NOT NULL,
  changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  actor TEXT NOT NULL DEFAULT 'lab6_demo',
  FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
);

CREATE TABLE IF NOT EXISTS route_assignment_audit (
  audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
  assignment_id INTEGER NOT NULL,
  route_id INTEGER NOT NULL,
  vehicle_id INTEGER NOT NULL,
  operation TEXT NOT NULL CHECK (operation IN ('INSERT', 'DELETE')),
  changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  actor TEXT NOT NULL DEFAULT 'lab6_demo'
);

DROP TRIGGER IF EXISTS trg_vehicle_state_audit_au;
CREATE TRIGGER trg_vehicle_state_audit_au
AFTER UPDATE OF vehicle_state_id ON vehicle
WHEN OLD.vehicle_state_id IS NOT NEW.vehicle_state_id
BEGIN
  INSERT INTO vehicle_state_audit(vehicle_id, old_state_id, new_state_id)
  VALUES (NEW.vehicle_id, OLD.vehicle_state_id, NEW.vehicle_state_id);
END;

DROP TRIGGER IF EXISTS trg_route_assignment_audit_ai;
CREATE TRIGGER trg_route_assignment_audit_ai
AFTER INSERT ON vehicle_route_assignment
BEGIN
  INSERT INTO route_assignment_audit(assignment_id, route_id, vehicle_id, operation)
  VALUES (NEW.assignment_id, NEW.route_id, NEW.vehicle_id, 'INSERT');
END;

DROP TRIGGER IF EXISTS trg_route_assignment_audit_ad;
CREATE TRIGGER trg_route_assignment_audit_ad
AFTER DELETE ON vehicle_route_assignment
BEGIN
  INSERT INTO route_assignment_audit(assignment_id, route_id, vehicle_id, operation)
  VALUES (OLD.assignment_id, OLD.route_id, OLD.vehicle_id, 'DELETE');
END;

SELECT name, type FROM sqlite_master
WHERE type = 'trigger' AND name LIKE 'trg_%_audit_%'
ORDER BY name;
