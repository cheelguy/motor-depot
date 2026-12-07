PRAGMA foreign_keys = ON;

-- Изменение состояния автобуса: AFTER UPDATE создает запись аудита.
BEGIN;
UPDATE vehicle SET vehicle_state_id =
  (SELECT vehicle_state_id FROM vehicle_state WHERE code = 'REP_CURRENT')
WHERE vehicle_id = 1;
COMMIT;
SELECT vehicle_id, old_state_id, new_state_id, actor FROM vehicle_state_audit
ORDER BY audit_id DESC LIMIT 1;

-- Вставка и удаление назначения маршрута: оба действия регистрируются.
BEGIN;
INSERT INTO vehicle_route_assignment(route_id, vehicle_id, start_date)
SELECT (SELECT route_id FROM route ORDER BY route_id LIMIT 1), 2, '2026-11-24'
WHERE NOT EXISTS (SELECT 1 FROM vehicle_route_assignment
                  WHERE vehicle_id = 2 AND end_date IS NULL);
SELECT assignment_id, route_id, vehicle_id, operation
FROM route_assignment_audit ORDER BY audit_id DESC LIMIT 1;
DELETE FROM vehicle_route_assignment
WHERE vehicle_id = 2 AND start_date = '2026-11-24';
COMMIT;
SELECT assignment_id, route_id, vehicle_id, operation
FROM route_assignment_audit ORDER BY audit_id DESC LIMIT 2;
