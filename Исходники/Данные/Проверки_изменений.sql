-- Дополняет действующие ограничения ЛР6 проверками при UPDATE.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;
CREATE TRIGGER trg_cargo_transport_bu BEFORE UPDATE ON cargo_transport
BEGIN
  SELECT RAISE(ABORT, 'грузоперевозку может выполнять только грузовое ТС')
  WHERE (SELECT c.transport_kind FROM vehicle v
           JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
          WHERE v.vehicle_id = NEW.vehicle_id) <> 'грузовой';
  SELECT RAISE(ABORT, 'масса груза превышает грузоподъемность ТС')
  WHERE (SELECT symbol FROM unit_ref WHERE unit_id = NEW.volume_unit_id) = 'т'
    AND NEW.cargo_volume > (SELECT payload_capacity FROM vehicle WHERE vehicle_id = NEW.vehicle_id);
END;

CREATE TRIGGER trg_route_assignment_bu BEFORE UPDATE ON vehicle_route_assignment
BEGIN
  SELECT RAISE(ABORT, 'на маршрут назначается только автобус или маршрутное такси')
  WHERE NOT EXISTS (SELECT 1 FROM vehicle v
                      JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
                     WHERE v.vehicle_id = NEW.vehicle_id
                       AND c.transport_kind = 'пассажирский' AND v.seating_capacity > 8);
  SELECT RAISE(ABORT, 'ТС списано: назначение после даты списания невозможно')
  WHERE EXISTS (SELECT 1 FROM vehicle v
                 WHERE v.vehicle_id = NEW.vehicle_id AND v.writeoff_date IS NOT NULL
                   AND (NEW.end_date IS NULL OR NEW.end_date > v.writeoff_date));
END;

CREATE TRIGGER trg_driver_assignment_bu BEFORE UPDATE ON driver_vehicle_assignment
BEGIN
  SELECT RAISE(ABORT, 'ТС списано: закрепление после даты списания невозможно')
  WHERE EXISTS (SELECT 1 FROM vehicle v
                 WHERE v.vehicle_id = NEW.vehicle_id AND v.writeoff_date IS NOT NULL
                   AND (NEW.end_date IS NULL OR NEW.end_date > v.writeoff_date));
END;
COMMIT;
