-- Структура базы данных приложения «Автопредприятие».
-- SQLite 3.30 или новее. Выполнять на пустой базе.
PRAGMA foreign_keys = ON;
BEGIN;

CREATE TABLE `personnel_event_type` (
  `event_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `event_type_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `position_ref` (
  `position_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `ok016_code` TEXT,
  `position_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `profession_ref` (
  `profession_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `profession_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `specialty_ref` (
  `specialty_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `specialty_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `qualification_ref` (
  `qualification_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `qualification_name` TEXT NOT NULL,
  `qualification_level` TEXT,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `personnel_document_type` (
  `document_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `document_type_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `termination_reason` (
  `termination_reason_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `reason_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `driver_license_category` (
  `license_category_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT NOT NULL,
  `category_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `vehicle_category` (
  `vehicle_category_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT NOT NULL,
  `category_name` TEXT NOT NULL,
  `description` TEXT
, transport_kind TEXT NOT NULL DEFAULT 'пассажирский'
  CONSTRAINT chk_vehicle_category_kind
  CHECK (transport_kind IN ('пассажирский', 'грузовой', 'вспомогательный')));

CREATE TABLE `cargo_type` (
  `cargo_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `cargo_type_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `work_type` (
  `work_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `work_type_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `unit_ref` (
  `unit_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `symbol` TEXT NOT NULL,
  `unit_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `node_type` (
  `node_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `node_type_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `operation_type` (
  `operation_type_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `operation_name` TEXT NOT NULL,
  `description` TEXT
);

CREATE TABLE `department` (
  `department_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `code` TEXT,
  `department_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `vehicle_make` (
  `make_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `make_name` TEXT NOT NULL,
  `description` TEXT,
  `is_active` INTEGER NOT NULL CHECK (`is_active` IN (0, 1))
);

CREATE TABLE `personnel_event` (
  `event_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `employee_id` INTEGER NOT NULL,
  `position_id` INTEGER,
  CONSTRAINT `fk_personnel_event_employee_id` FOREIGN KEY (`employee_id`) REFERENCES `employee` (`employee_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_personnel_event_position_id` FOREIGN KEY (`position_id`) REFERENCES `position_ref` (`position_id`) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE `brigade` (
  `brigade_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `foreman_employee_id` INTEGER,
  `brigade_name` TEXT NOT NULL,
  CONSTRAINT `fk_brigade_foreman_employee_id` FOREIGN KEY (`foreman_employee_id`) REFERENCES `employee` (`employee_id`) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE `maintenance_staff` (
  `staff_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `employee_id` INTEGER NOT NULL,
  `brigade_id` INTEGER,
  `specialty_id` INTEGER,
  CONSTRAINT `fk_maintenance_staff_employee_id` FOREIGN KEY (`employee_id`) REFERENCES `employee` (`employee_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_maintenance_staff_brigade_id` FOREIGN KEY (`brigade_id`) REFERENCES `brigade` (`brigade_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_maintenance_staff_specialty_id` FOREIGN KEY (`specialty_id`) REFERENCES `specialty_ref` (`specialty_id`) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE `garage` (
  `garage_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `garage_name` TEXT NOT NULL,
  `street_id` INTEGER,
  `house` TEXT,
  `building` TEXT,
  `postal_code` TEXT,
  `vehicle_category_id` INTEGER,
  `manager_employee_id` INTEGER,
  CONSTRAINT `fk_garage_street_id` FOREIGN KEY (`street_id`) REFERENCES `street` (`street_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_garage_vehicle_category_id` FOREIGN KEY (`vehicle_category_id`) REFERENCES `vehicle_category` (`vehicle_category_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_garage_manager_employee_id` FOREIGN KEY (`manager_employee_id`) REFERENCES `employee` (`employee_id`) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE `route` (
  `route_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `route_number` TEXT NOT NULL,
  `route_name` TEXT,
  CONSTRAINT `uq_route_number` UNIQUE (`route_number`)
);

CREATE TABLE `vehicle_node` (
  `node_id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `node_name` TEXT NOT NULL,
  `node_type_id` INTEGER,
  CONSTRAINT `fk_vehicle_node_node_type_id` FOREIGN KEY (`node_type_id`) REFERENCES `node_type` (`node_type_id`) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "street" (
  street_id   INTEGER PRIMARY KEY AUTOINCREMENT,
  street_name TEXT NOT NULL CONSTRAINT chk_street_name CHECK (length(trim(street_name)) > 0),
  street_type TEXT NOT NULL DEFAULT 'улица' CONSTRAINT chk_street_type
              CHECK (street_type IN ('улица', 'проспект', 'переулок', 'площадь',
                                     'шоссе', 'бульвар', 'проезд', 'набережная')),
  is_active   INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE "vehicle_state" (
  vehicle_state_id INTEGER PRIMARY KEY AUTOINCREMENT,
  code        TEXT NOT NULL,
  state_name  TEXT NOT NULL CONSTRAINT chk_vehicle_state_name
              CHECK (state_name IN ('исправен', 'в ремонте', 'неисправен', 'списан')),
  description TEXT
);

CREATE TABLE "employee" (
  employee_id INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name   TEXT NOT NULL CONSTRAINT chk_employee_full_name CHECK (instr(trim(full_name), ' ') > 0),
  gender      TEXT CONSTRAINT chk_employee_gender CHECK (gender IN ('М', 'Ж')),
  birth_date  TEXT CONSTRAINT chk_employee_birth_date
              CHECK (birth_date = date(birth_date) AND birth_date >= '1940-01-01'),
  street_id   INTEGER,
  house       TEXT,
  building    TEXT,
  apartment   TEXT,
  postal_code TEXT CONSTRAINT chk_employee_postal_code
              CHECK (postal_code GLOB '[0-9][0-9][0-9][0-9][0-9][0-9]'),
  work_experience_years NUMERIC CONSTRAINT chk_employee_experience
              CHECK (work_experience_years BETWEEN 0 AND 60),
  event_type_id INTEGER,
  CONSTRAINT fk_employee_street_id FOREIGN KEY (street_id) REFERENCES street (street_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_employee_event_type_id FOREIGN KEY (event_type_id) REFERENCES personnel_event_type (event_type_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "work_book" (
  work_book_id          INTEGER PRIMARY KEY AUTOINCREMENT,
  employee_id           INTEGER NOT NULL,
  position_id           INTEGER,
  event_id              INTEGER,
  termination_reason_id INTEGER,
  document_type_id      INTEGER,
  basis_document_date   TEXT,
  basis_document_number TEXT,
  event_date            TEXT NOT NULL,
  workplace             TEXT NOT NULL DEFAULT 'основное место работы',
  profession_id         INTEGER,
  specialty_id          INTEGER,
  qualification_id      INTEGER,
  department_id         INTEGER,
  hire_date             TEXT NOT NULL,
  dismissal_date        TEXT,
  CONSTRAINT chk_work_book_dates CHECK (event_date >= hire_date
             AND (dismissal_date IS NULL OR dismissal_date >= hire_date)),
  CONSTRAINT chk_work_book_dismissal_reason
             CHECK ((dismissal_date IS NULL) = (termination_reason_id IS NULL)),
  CONSTRAINT chk_work_book_basis_date
             CHECK (basis_document_date IS NULL OR basis_document_date <= event_date),
  CONSTRAINT chk_work_book_workplace CHECK (workplace IN ('основное место работы',
             'внутреннее совместительство', 'внешнее совместительство')),
  CONSTRAINT fk_work_book_employee_id FOREIGN KEY (employee_id) REFERENCES employee (employee_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_position_id FOREIGN KEY (position_id) REFERENCES position_ref (position_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_event_id FOREIGN KEY (event_id) REFERENCES personnel_event (event_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_termination_reason_id FOREIGN KEY (termination_reason_id) REFERENCES termination_reason (termination_reason_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_document_type_id FOREIGN KEY (document_type_id) REFERENCES personnel_document_type (document_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_profession_id FOREIGN KEY (profession_id) REFERENCES profession_ref (profession_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_specialty_id FOREIGN KEY (specialty_id) REFERENCES specialty_ref (specialty_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_qualification_id FOREIGN KEY (qualification_id) REFERENCES qualification_ref (qualification_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_book_department_id FOREIGN KEY (department_id) REFERENCES department (department_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "driver" (
  driver_id                INTEGER PRIMARY KEY AUTOINCREMENT,
  employee_id              INTEGER NOT NULL,
  brigade_id               INTEGER,
  license_category_id      INTEGER NOT NULL,
  driving_experience_years NUMERIC NOT NULL DEFAULT 0 CONSTRAINT chk_driver_experience
                           CHECK (driving_experience_years BETWEEN 0 AND 60),
  CONSTRAINT fk_driver_employee_id FOREIGN KEY (employee_id) REFERENCES employee (employee_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_driver_brigade_id FOREIGN KEY (brigade_id) REFERENCES brigade (brigade_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_driver_license_category_id FOREIGN KEY (license_category_id) REFERENCES driver_license_category (license_category_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "vehicle_model" (
  model_id   INTEGER PRIMARY KEY AUTOINCREMENT,
  make_id    INTEGER NOT NULL,
  model_name TEXT NOT NULL,
  year_from  INTEGER CONSTRAINT chk_vehicle_model_year_from CHECK (year_from BETWEEN 1950 AND 2100),
  year_to    INTEGER,
  is_active  INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  CONSTRAINT chk_vehicle_model_years CHECK (year_to IS NULL OR year_to >= year_from),
  CONSTRAINT fk_vehicle_model_make_id FOREIGN KEY (make_id) REFERENCES vehicle_make (make_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "vehicle" (
  vehicle_id          INTEGER PRIMARY KEY AUTOINCREMENT,
  make_id             INTEGER,
  model_id            INTEGER,
  vehicle_category_id INTEGER NOT NULL,
  color               TEXT,
  engine_number       TEXT,
  registration_number TEXT NOT NULL,
  body_number         TEXT,
  chassis_number      TEXT,
  manufacture_date    TEXT,
  received_date       TEXT NOT NULL DEFAULT CURRENT_DATE,
  writeoff_date       TEXT,
  current_mileage     NUMERIC NOT NULL DEFAULT 0 CONSTRAINT chk_vehicle_mileage CHECK (current_mileage >= 0),
  inventory_number    TEXT NOT NULL,
  last_overhaul_date  TEXT,
  vehicle_state_id    INTEGER NOT NULL,
  payload_capacity    NUMERIC CONSTRAINT chk_vehicle_payload CHECK (payload_capacity > 0 AND payload_capacity <= 60),
  cargo_type_id       INTEGER,
  passenger_capacity  INTEGER CONSTRAINT chk_vehicle_passenger_capacity CHECK (passenger_capacity BETWEEN 1 AND 250),
  seating_capacity    INTEGER,
  garage_id           INTEGER,
  -- Х000ХХ00, Х000ХХ000 (тип 1) и ХХ00000, ХХ000000 (тип 1Б), только буквы А В Е К М Н О Р С Т У Х
  CONSTRAINT chk_vehicle_registration_format CHECK (
       registration_number GLOB '[АВЕКМНОРСТУХ][0-9][0-9][0-9][АВЕКМНОРСТУХ][АВЕКМНОРСТУХ][0-9][0-9]'
    OR registration_number GLOB '[АВЕКМНОРСТУХ][0-9][0-9][0-9][АВЕКМНОРСТУХ][АВЕКМНОРСТУХ][0-9][0-9][0-9]'
    OR registration_number GLOB '[АВЕКМНОРСТУХ][АВЕКМНОРСТУХ][0-9][0-9][0-9][0-9][0-9]'
    OR registration_number GLOB '[АВЕКМНОРСТУХ][АВЕКМНОРСТУХ][0-9][0-9][0-9][0-9][0-9][0-9]'),
  CONSTRAINT chk_vehicle_seats CHECK (seating_capacity IS NULL
             OR (seating_capacity > 0 AND seating_capacity <= passenger_capacity)),
  CONSTRAINT chk_vehicle_dates CHECK ((manufacture_date IS NULL OR manufacture_date <= received_date)
             AND (writeoff_date IS NULL OR writeoff_date >= received_date)
             AND (last_overhaul_date IS NULL OR last_overhaul_date >= manufacture_date)),
  CONSTRAINT fk_vehicle_make_id FOREIGN KEY (make_id) REFERENCES vehicle_make (make_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_model_id FOREIGN KEY (model_id) REFERENCES vehicle_model (model_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_vehicle_category_id FOREIGN KEY (vehicle_category_id) REFERENCES vehicle_category (vehicle_category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_vehicle_state_id FOREIGN KEY (vehicle_state_id) REFERENCES vehicle_state (vehicle_state_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_cargo_type_id FOREIGN KEY (cargo_type_id) REFERENCES cargo_type (cargo_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_garage_id FOREIGN KEY (garage_id) REFERENCES garage (garage_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT uq_vehicle_registration UNIQUE (registration_number)
);

CREATE TABLE "driver_vehicle_assignment" (
  assignment_id INTEGER PRIMARY KEY AUTOINCREMENT,
  driver_id     INTEGER NOT NULL,
  vehicle_id    INTEGER NOT NULL,
  start_date    TEXT NOT NULL DEFAULT CURRENT_DATE,
  end_date      TEXT,
  CONSTRAINT chk_dva_dates CHECK (end_date IS NULL OR end_date >= start_date),
  CONSTRAINT fk_driver_vehicle_assignment_driver_id FOREIGN KEY (driver_id) REFERENCES driver (driver_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_driver_vehicle_assignment_vehicle_id FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "vehicle_route_assignment" (
  assignment_id INTEGER PRIMARY KEY AUTOINCREMENT,
  route_id      INTEGER NOT NULL,
  vehicle_id    INTEGER NOT NULL,
  start_date    TEXT NOT NULL DEFAULT CURRENT_DATE,
  end_date      TEXT,
  CONSTRAINT chk_vra_dates CHECK (end_date IS NULL OR end_date >= start_date),
  CONSTRAINT fk_vehicle_route_assignment_route_id FOREIGN KEY (route_id) REFERENCES route (route_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_route_assignment_vehicle_id FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "passenger_flow" (
  record_id        INTEGER PRIMARY KEY AUTOINCREMENT,
  route_id         INTEGER NOT NULL,
  record_date      TEXT NOT NULL DEFAULT CURRENT_DATE,
  passengers_count INTEGER NOT NULL CONSTRAINT chk_passenger_flow_count CHECK (passengers_count >= 0),
  unit_id          INTEGER,
  CONSTRAINT fk_passenger_flow_route_id FOREIGN KEY (route_id) REFERENCES route (route_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_passenger_flow_unit_id FOREIGN KEY (unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "vehicle_usage" (
  record_id         INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle_id        INTEGER NOT NULL,
  record_date       TEXT NOT NULL DEFAULT CURRENT_DATE,
  period_mileage    NUMERIC CONSTRAINT chk_vehicle_usage_mileage CHECK (period_mileage >= 0),
  mileage_unit_id   INTEGER,
  odometer_reading  NUMERIC CONSTRAINT chk_vehicle_usage_odometer CHECK (odometer_reading >= 0),
  odometer_unit_id  INTEGER,
  usage_intensity   NUMERIC CONSTRAINT chk_vehicle_usage_intensity CHECK (usage_intensity BETWEEN 0 AND 100),
  intensity_unit_id INTEGER,
  CONSTRAINT fk_vehicle_usage_vehicle_id FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_usage_mileage_unit_id FOREIGN KEY (mileage_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_usage_odometer_unit_id FOREIGN KEY (odometer_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vehicle_usage_intensity_unit_id FOREIGN KEY (intensity_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "repair" (
  repair_id      INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle_id     INTEGER NOT NULL,
  brigade_id     INTEGER,
  start_date     TEXT NOT NULL,
  end_date       TEXT,
  work_type_id   INTEGER,
  work_volume    NUMERIC CONSTRAINT chk_repair_volume CHECK (work_volume > 0),
  volume_unit_id INTEGER,
  repair_cost    NUMERIC NOT NULL DEFAULT 0 CONSTRAINT chk_repair_cost CHECK (repair_cost >= 0),
  cost_unit_id   INTEGER,
  CONSTRAINT chk_repair_dates CHECK (end_date IS NULL OR end_date >= start_date),
  CONSTRAINT fk_repair_vehicle_id FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_brigade_id FOREIGN KEY (brigade_id) REFERENCES brigade (brigade_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_work_type_id FOREIGN KEY (work_type_id) REFERENCES work_type (work_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_volume_unit_id FOREIGN KEY (volume_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_cost_unit_id FOREIGN KEY (cost_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "work_performance" (
  performance_id INTEGER PRIMARY KEY AUTOINCREMENT,
  repair_id      INTEGER NOT NULL,
  staff_id       INTEGER NOT NULL,
  work_type_id   INTEGER,
  work_volume    NUMERIC CONSTRAINT chk_work_performance_volume CHECK (work_volume > 0),
  volume_unit_id INTEGER,
  hours_spent    NUMERIC CONSTRAINT chk_work_performance_hours CHECK (hours_spent > 0),
  time_unit_id   INTEGER,
  CONSTRAINT fk_work_performance_repair_id FOREIGN KEY (repair_id) REFERENCES repair (repair_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_performance_staff_id FOREIGN KEY (staff_id) REFERENCES maintenance_staff (staff_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_performance_work_type_id FOREIGN KEY (work_type_id) REFERENCES work_type (work_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_performance_volume_unit_id FOREIGN KEY (volume_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_work_performance_time_unit_id FOREIGN KEY (time_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "repair_node_usage" (
  usage_id          INTEGER PRIMARY KEY AUTOINCREMENT,
  repair_id         INTEGER NOT NULL,
  node_id           INTEGER NOT NULL,
  quantity          NUMERIC NOT NULL CONSTRAINT chk_node_usage_quantity CHECK (quantity > 0),
  unit_id           INTEGER,
  operation_type_id INTEGER,
  CONSTRAINT fk_repair_node_usage_repair_id FOREIGN KEY (repair_id) REFERENCES repair (repair_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_node_usage_node_id FOREIGN KEY (node_id) REFERENCES vehicle_node (node_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_node_usage_unit_id FOREIGN KEY (unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_repair_node_usage_operation_type_id FOREIGN KEY (operation_type_id) REFERENCES operation_type (operation_type_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE "cargo_transport" (
  transport_id          INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle_id            INTEGER NOT NULL,
  transport_date        TEXT NOT NULL DEFAULT CURRENT_DATE,
  cargo_volume          NUMERIC NOT NULL CONSTRAINT chk_cargo_volume CHECK (cargo_volume > 0),
  volume_unit_id        INTEGER,
  origin_street_id      INTEGER,
  origin_house          TEXT,
  origin_building       TEXT,
  destination_street_id INTEGER,
  destination_house     TEXT,
  destination_building  TEXT,
  CONSTRAINT chk_cargo_route CHECK (NOT (origin_street_id = destination_street_id
             AND origin_house = destination_house
             AND coalesce(origin_building, '') = coalesce(destination_building, ''))),
  CONSTRAINT fk_cargo_transport_vehicle_id FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_cargo_transport_volume_unit_id FOREIGN KEY (volume_unit_id) REFERENCES unit_ref (unit_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_cargo_transport_origin_street_id FOREIGN KEY (origin_street_id) REFERENCES street (street_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_cargo_transport_destination_street_id FOREIGN KEY (destination_street_id) REFERENCES street (street_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE mv_repair_cost(
  vehicle_id INT,
  registration_number TEXT,
  model_name TEXT,
  category_name TEXT,
  repair_count,
  total_cost,
  avg_cost INT,
  last_repair
);

CREATE TABLE mv_refresh_log (
  view_name    TEXT PRIMARY KEY,
  refreshed_at TEXT NOT NULL,
  row_count    INTEGER NOT NULL
);

CREATE TABLE fn_catalog (
  name        TEXT PRIMARY KEY,
  n_args      INTEGER NOT NULL CHECK (n_args BETWEEN 0 AND 5),
  returns     TEXT NOT NULL,
  body        TEXT NOT NULL,
  description TEXT
);

CREATE UNIQUE INDEX uq_personnel_event_type_code ON personnel_event_type (code);

CREATE UNIQUE INDEX uq_position_ok016_code       ON position_ref (ok016_code);

CREATE UNIQUE INDEX uq_profession_code           ON profession_ref (code);

CREATE UNIQUE INDEX uq_specialty_code            ON specialty_ref (code);

CREATE UNIQUE INDEX uq_qualification_code        ON qualification_ref (code);

CREATE UNIQUE INDEX uq_document_type_code        ON personnel_document_type (code);

CREATE UNIQUE INDEX uq_termination_reason_code   ON termination_reason (code);

CREATE UNIQUE INDEX uq_license_category_code     ON driver_license_category (code);

CREATE UNIQUE INDEX uq_vehicle_category_code     ON vehicle_category (code);

CREATE UNIQUE INDEX uq_cargo_type_code           ON cargo_type (code);

CREATE UNIQUE INDEX uq_work_type_code            ON work_type (code);

CREATE UNIQUE INDEX uq_unit_symbol               ON unit_ref (symbol);

CREATE UNIQUE INDEX uq_node_type_code            ON node_type (code);

CREATE UNIQUE INDEX uq_operation_type_code       ON operation_type (code);

CREATE UNIQUE INDEX uq_department_code           ON department (code);

CREATE UNIQUE INDEX uq_vehicle_make_name        ON vehicle_make (make_name);

CREATE UNIQUE INDEX uq_garage_name              ON garage (garage_name);

CREATE UNIQUE INDEX uq_brigade_name             ON brigade (brigade_name);

CREATE UNIQUE INDEX uq_vehicle_node_name        ON vehicle_node (node_name);

CREATE UNIQUE INDEX uq_maintenance_staff_employee ON maintenance_staff (employee_id);

CREATE UNIQUE INDEX uq_street_name_type ON street (street_name, street_type);

CREATE UNIQUE INDEX uq_vehicle_state_code ON vehicle_state (code);

CREATE UNIQUE INDEX uq_work_book_event ON work_book (event_id);

CREATE UNIQUE INDEX uq_driver_employee ON driver (employee_id);

CREATE UNIQUE INDEX uq_vehicle_model_make_name ON vehicle_model (make_id, model_name);

CREATE UNIQUE INDEX uq_vehicle_inventory_number ON vehicle (inventory_number);

CREATE UNIQUE INDEX uq_vehicle_engine_number    ON vehicle (engine_number);

CREATE UNIQUE INDEX uq_vehicle_body_number      ON vehicle (body_number);

CREATE UNIQUE INDEX uq_vehicle_chassis_number   ON vehicle (chassis_number);

CREATE INDEX idx_assignment_driver_dates ON driver_vehicle_assignment (driver_id, start_date, end_date);

CREATE UNIQUE INDEX uq_driver_active_assignment ON driver_vehicle_assignment (driver_id)
  WHERE end_date IS NULL;

CREATE INDEX idx_route_assignment_dates ON vehicle_route_assignment (route_id, start_date, end_date);

CREATE UNIQUE INDEX uq_vehicle_active_route ON vehicle_route_assignment (vehicle_id)
  WHERE end_date IS NULL;

CREATE UNIQUE INDEX uq_passenger_flow_route_date ON passenger_flow (route_id, record_date);

CREATE UNIQUE INDEX uq_vehicle_usage_vehicle_date ON vehicle_usage (vehicle_id, record_date);

CREATE UNIQUE INDEX uq_mv_repair_cost_vehicle ON mv_repair_cost (vehicle_id);

CREATE TRIGGER trg_vehicle_kind_bi BEFORE INSERT ON vehicle
BEGIN
  SELECT RAISE(ABORT, 'грузовому ТС нужны грузоподъемность и тип груза, без пассажировместимости')
  WHERE (SELECT transport_kind FROM vehicle_category
          WHERE vehicle_category_id = NEW.vehicle_category_id) = 'грузовой'
    AND (NEW.payload_capacity IS NULL OR NEW.cargo_type_id IS NULL
         OR NEW.passenger_capacity IS NOT NULL OR NEW.seating_capacity IS NOT NULL);
  SELECT RAISE(ABORT, 'пассажирскому ТС нужны вместимость и число мест, без грузовых характеристик')
  WHERE (SELECT transport_kind FROM vehicle_category
          WHERE vehicle_category_id = NEW.vehicle_category_id) = 'пассажирский'
    AND (NEW.passenger_capacity IS NULL OR NEW.seating_capacity IS NULL
         OR NEW.payload_capacity IS NOT NULL OR NEW.cargo_type_id IS NOT NULL);
END;

CREATE TRIGGER trg_vehicle_kind_bu BEFORE UPDATE OF vehicle_category_id, payload_capacity,
  cargo_type_id, passenger_capacity, seating_capacity ON vehicle
BEGIN
  SELECT RAISE(ABORT, 'грузовому ТС нужны грузоподъемность и тип груза, без пассажировместимости')
  WHERE (SELECT transport_kind FROM vehicle_category
          WHERE vehicle_category_id = NEW.vehicle_category_id) = 'грузовой'
    AND (NEW.payload_capacity IS NULL OR NEW.cargo_type_id IS NULL
         OR NEW.passenger_capacity IS NOT NULL OR NEW.seating_capacity IS NOT NULL);
  SELECT RAISE(ABORT, 'пассажирскому ТС нужны вместимость и число мест, без грузовых характеристик')
  WHERE (SELECT transport_kind FROM vehicle_category
          WHERE vehicle_category_id = NEW.vehicle_category_id) = 'пассажирский'
    AND (NEW.passenger_capacity IS NULL OR NEW.seating_capacity IS NULL
         OR NEW.payload_capacity IS NOT NULL OR NEW.cargo_type_id IS NOT NULL);
END;

CREATE TRIGGER trg_cargo_transport_bi BEFORE INSERT ON cargo_transport
BEGIN
  SELECT RAISE(ABORT, 'грузоперевозку может выполнять только грузовое ТС')
  WHERE (SELECT c.transport_kind FROM vehicle v
           JOIN vehicle_category c ON c.vehicle_category_id = v.vehicle_category_id
          WHERE v.vehicle_id = NEW.vehicle_id) <> 'грузовой';
  SELECT RAISE(ABORT, 'масса груза превышает грузоподъемность ТС')
  WHERE (SELECT symbol FROM unit_ref WHERE unit_id = NEW.volume_unit_id) = 'т'
    AND NEW.cargo_volume > (SELECT payload_capacity FROM vehicle WHERE vehicle_id = NEW.vehicle_id);
END;

CREATE TRIGGER trg_route_assignment_bi BEFORE INSERT ON vehicle_route_assignment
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

CREATE TRIGGER trg_driver_assignment_bi BEFORE INSERT ON driver_vehicle_assignment
BEGIN
  SELECT RAISE(ABORT, 'ТС списано: закрепление после даты списания невозможно')
  WHERE EXISTS (SELECT 1 FROM vehicle v
                 WHERE v.vehicle_id = NEW.vehicle_id AND v.writeoff_date IS NOT NULL
                   AND (NEW.end_date IS NULL OR NEW.end_date > v.writeoff_date));
END;

CREATE TRIGGER trg_work_book_retention_bd BEFORE DELETE ON work_book
BEGIN
  SELECT RAISE(ABORT, 'сведения об уволенном сотруднике хранятся 5 лет со дня увольнения')
  WHERE NOT EXISTS (SELECT 1 FROM work_book wb
                     WHERE wb.employee_id = OLD.employee_id
                       AND wb.dismissal_date IS NOT NULL
                       AND wb.dismissal_date <= date('now', '-5 years'));
END;

CREATE VIEW v_passenger_vehicle (vehicle_id, reg_number, inv_number, model_id,
       category_id, state_id, capacity, seats, received, writeoff, garage_id) AS
SELECT vehicle_id, registration_number, inventory_number, model_id,
       vehicle_category_id, vehicle_state_id, passenger_capacity,
       seating_capacity, received_date, writeoff_date, garage_id
FROM vehicle
WHERE vehicle_category_id IN (SELECT vehicle_category_id FROM vehicle_category
                              WHERE transport_kind = 'пассажирский')
  AND writeoff_date IS NULL;

CREATE VIEW v_bus_serviceable AS
SELECT *
FROM v_passenger_vehicle
WHERE category_id IN (SELECT vehicle_category_id FROM vehicle_category
                      WHERE code IN ('BUS_L', 'BUS_M'))
  AND state_id IN (SELECT vehicle_state_id FROM vehicle_state
                   WHERE state_name = 'исправен');

CREATE TRIGGER trg_v_passenger_vehicle_ii INSTEAD OF INSERT ON v_passenger_vehicle
BEGIN
  INSERT INTO vehicle (make_id, model_id, vehicle_category_id, registration_number,
                       inventory_number, vehicle_state_id, passenger_capacity,
                       seating_capacity, received_date, writeoff_date, garage_id)
  VALUES ((SELECT make_id FROM vehicle_model WHERE model_id = NEW.model_id),
          NEW.model_id, NEW.category_id, NEW.reg_number,
          NEW.inv_number, NEW.state_id, NEW.capacity,
          NEW.seats, COALESCE(NEW.received, CURRENT_DATE),
          NEW.writeoff, NEW.garage_id);
END;

CREATE TRIGGER trg_v_passenger_vehicle_iu INSTEAD OF UPDATE ON v_passenger_vehicle
BEGIN
  UPDATE vehicle
     SET registration_number = NEW.reg_number,
         inventory_number    = NEW.inv_number,
         model_id            = NEW.model_id,
         vehicle_category_id = NEW.category_id,
         vehicle_state_id    = NEW.state_id,
         passenger_capacity  = NEW.capacity,
         seating_capacity    = NEW.seats,
         received_date       = NEW.received,
         writeoff_date       = NEW.writeoff,
         garage_id           = NEW.garage_id
   WHERE vehicle_id = OLD.vehicle_id;
END;

CREATE TRIGGER trg_v_bus_serviceable_ii INSTEAD OF INSERT ON v_bus_serviceable
BEGIN
  SELECT RAISE(ABORT, 'CASCADED CHECK OPTION: строка нарушает условие представления v_bus_serviceable')
  WHERE NOT (COALESCE(NEW.category_id IN (SELECT vehicle_category_id FROM vehicle_category
                                          WHERE code IN ('BUS_L', 'BUS_M')), 0)
             AND COALESCE(NEW.state_id IN (SELECT vehicle_state_id FROM vehicle_state
                                            WHERE state_name = 'исправен'), 0));
  SELECT RAISE(ABORT, 'CASCADED CHECK OPTION: строка нарушает условие базового представления v_passenger_vehicle')
  WHERE NOT (COALESCE(NEW.category_id IN (SELECT vehicle_category_id FROM vehicle_category
                                          WHERE transport_kind = 'пассажирский'), 0)
             AND NEW.writeoff IS NULL);
  INSERT INTO v_passenger_vehicle (reg_number, inv_number, model_id,
                                   category_id, state_id, capacity,
                                   seats, received, writeoff, garage_id)
  VALUES (NEW.reg_number, NEW.inv_number, NEW.model_id,
          NEW.category_id, NEW.state_id, NEW.capacity,
          NEW.seats, NEW.received, NEW.writeoff, NEW.garage_id);
END;

CREATE TRIGGER trg_v_bus_serviceable_iu INSTEAD OF UPDATE ON v_bus_serviceable
BEGIN
  SELECT RAISE(ABORT, 'CASCADED CHECK OPTION: строка нарушает условие представления v_bus_serviceable')
  WHERE NOT (COALESCE(NEW.category_id IN (SELECT vehicle_category_id FROM vehicle_category
                                          WHERE code IN ('BUS_L', 'BUS_M')), 0)
             AND COALESCE(NEW.state_id IN (SELECT vehicle_state_id FROM vehicle_state
                                            WHERE state_name = 'исправен'), 0));
  SELECT RAISE(ABORT, 'CASCADED CHECK OPTION: строка нарушает условие базового представления v_passenger_vehicle')
  WHERE NOT (COALESCE(NEW.category_id IN (SELECT vehicle_category_id FROM vehicle_category
                                          WHERE transport_kind = 'пассажирский'), 0)
             AND NEW.writeoff IS NULL);
  UPDATE v_passenger_vehicle
     SET reg_number  = NEW.reg_number,
         inv_number  = NEW.inv_number,
         model_id    = NEW.model_id,
         category_id = NEW.category_id,
         state_id    = NEW.state_id,
         capacity    = NEW.capacity,
         seats       = NEW.seats,
         received    = NEW.received,
         writeoff    = NEW.writeoff,
         garage_id   = NEW.garage_id
   WHERE vehicle_id = OLD.vehicle_id;
END;

CREATE VIEW mv_repair_cost_def AS
SELECT v.vehicle_id,
       v.registration_number,
       vm.model_name,
       vc.category_name,
       COUNT(r.repair_id)          AS repair_count,
       SUM(r.repair_cost)          AS total_cost,
       CAST(ROUND(AVG(r.repair_cost)) AS INTEGER) AS avg_cost,
       MAX(r.start_date)           AS last_repair
FROM vehicle v
JOIN vehicle_model vm    ON vm.model_id = v.model_id
JOIN vehicle_category vc ON vc.vehicle_category_id = v.vehicle_category_id
JOIN repair r            ON r.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_id;

CREATE TABLE vehicle_state_audit (
  audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle_id INTEGER NOT NULL,
  old_state_id INTEGER,
  new_state_id INTEGER NOT NULL,
  changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  actor TEXT NOT NULL DEFAULT 'lab6_demo',
  FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id)
);

CREATE TABLE route_assignment_audit (
  audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
  assignment_id INTEGER NOT NULL,
  route_id INTEGER NOT NULL,
  vehicle_id INTEGER NOT NULL,
  operation TEXT NOT NULL CHECK (operation IN ('INSERT', 'DELETE')),
  changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  actor TEXT NOT NULL DEFAULT 'lab6_demo'
);

CREATE TRIGGER trg_vehicle_state_audit_au
AFTER UPDATE OF vehicle_state_id ON vehicle
WHEN OLD.vehicle_state_id IS NOT NEW.vehicle_state_id
BEGIN
  INSERT INTO vehicle_state_audit(vehicle_id, old_state_id, new_state_id)
  VALUES (NEW.vehicle_id, OLD.vehicle_state_id, NEW.vehicle_state_id);
END;

CREATE TRIGGER trg_route_assignment_audit_ai
AFTER INSERT ON vehicle_route_assignment
BEGIN
  INSERT INTO route_assignment_audit(assignment_id, route_id, vehicle_id, operation)
  VALUES (NEW.assignment_id, NEW.route_id, NEW.vehicle_id, 'INSERT');
END;

CREATE TRIGGER trg_route_assignment_audit_ad
AFTER DELETE ON vehicle_route_assignment
BEGIN
  INSERT INTO route_assignment_audit(assignment_id, route_id, vehicle_id, operation)
  VALUES (OLD.assignment_id, OLD.route_id, OLD.vehicle_id, 'DELETE');
END;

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
  UNIQUE (parent_id, display_order),
  CHECK ((dll_name IS NULL) = (function_name IS NULL)),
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

-- Запросы выходных документов и описание их параметров.
CREATE TABLE report_query (
  menu_id     INTEGER PRIMARY KEY REFERENCES menu(menu_id) ON DELETE CASCADE,
  query_text  TEXT NOT NULL CHECK (length(trim(query_text)) > 0),
  description TEXT
);

CREATE TABLE report_parameter (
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
CREATE TRIGGER trg_report_query_document BEFORE INSERT ON report_query
WHEN (SELECT dll_name IS NOT 'MotorDepot.Documents.dll' OR function_name IS NOT 'ShowReport'
      FROM menu WHERE menu_id = NEW.menu_id)
BEGIN
  SELECT RAISE(ABORT, 'Запрос задаётся только для пункта раздела «Документы».');
END;

CREATE VIEW v_user_rights AS
SELECT u.login, m.menu_id, m.item_name, r.r, r.w, r.e, r.d
FROM user_right r JOIN app_user u USING (user_id) JOIN menu m USING (menu_id)
WHERE u.is_active = 1
ORDER BY u.user_id, m.menu_id;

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

CREATE VIEW lr6_report_01 AS
SELECT b.reg_number AS гос_номер, vm.model_name AS модель,
       vs.description AS состояние,
       COALESCE(r.route_number, '—') AS маршрут,
       COALESCE(r.route_name, 'не распределен') AS направление
FROM v_bus_serviceable b
JOIN vehicle_model vm ON vm.model_id = b.model_id
JOIN vehicle_state vs ON vs.vehicle_state_id = b.state_id
LEFT JOIN vehicle_route_assignment a ON a.vehicle_id = b.vehicle_id AND a.end_date IS NULL
LEFT JOIN route r ON r.route_id = a.route_id
ORDER BY CAST(r.route_number AS INTEGER), b.reg_number;

CREATE VIEW lr6_report_02 AS
SELECT b.reg_number AS гос_номер, vm.model_name AS модель,
       b.received AS поступил, g.garage_name AS гараж
FROM v_bus_serviceable b
JOIN vehicle_model vm ON vm.model_id = b.model_id
JOIN garage g ON g.garage_id = b.garage_id
WHERE NOT EXISTS (SELECT 1 FROM driver_vehicle_assignment a
                  WHERE a.vehicle_id = b.vehicle_id AND a.end_date IS NULL);

CREATE VIEW lr6_report_03 AS
SELECT g.garage_name AS гараж, vc.category_name AS категория,
       COUNT(*) AS ТС, SUM(p.capacity) AS вместимость,
       SUM(p.seats) AS мест_сидя,
       SUM(vs.state_name = 'исправен') AS исправных
FROM v_passenger_vehicle p
JOIN garage g            ON g.garage_id = p.garage_id
JOIN vehicle_category vc ON vc.vehicle_category_id = p.category_id
JOIN vehicle_state vs    ON vs.vehicle_state_id = p.state_id
GROUP BY g.garage_name, vc.category_name
ORDER BY g.garage_name;

CREATE VIEW lr6_report_04 AS
WITH flow AS (
  SELECT route_id, SUM(passengers_count) AS passengers, COUNT(*) AS days
  FROM passenger_flow
  WHERE record_date BETWEEN '2026-10-01' AND '2026-10-31'
  GROUP BY route_id),
fleet AS (
  SELECT route_id, COUNT(*) AS vehicles
  FROM vehicle_route_assignment WHERE end_date IS NULL
  GROUP BY route_id)
SELECT r.route_number AS маршрут, f.passengers AS пассажиров, f.days AS дней,
       COALESCE(t.vehicles, 0) AS ТС,
       CASE WHEN t.vehicles IS NULL THEN NULL
            ELSE ROUND(1.0 * f.passengers / f.days / t.vehicles) END AS в_день_на_ТС
FROM flow f
JOIN route r ON r.route_id = f.route_id
LEFT JOIN fleet t ON t.route_id = f.route_id
ORDER BY в_день_на_ТС DESC NULLS FIRST;

CREATE VIEW lr6_report_06 AS
SELECT category_name AS категория, SUM(repair_count) AS ремонтов,
       SUM(total_cost) AS затраты,
       ROUND(100.0 * SUM(total_cost) / SUM(SUM(total_cost)) OVER (), 1) AS доля_проц
FROM mv_repair_cost_def
GROUP BY category_name
ORDER BY затраты DESC;

CREATE VIEW lr6_report_07 AS
SELECT vc.transport_kind AS вид, m.registration_number AS гос_номер,
       m.model_name AS модель, m.total_cost AS затраты,
       RANK() OVER (PARTITION BY vc.transport_kind ORDER BY m.total_cost DESC) AS место
FROM mv_repair_cost_def m
JOIN vehicle_category vc ON vc.category_name = m.category_name
ORDER BY вид, место;

CREATE VIEW lr6_report_08 AS
SELECT registration_number AS гос_номер, model_name AS модель,
       category_name AS категория, total_cost AS затраты,
       (SELECT CAST(ROUND(AVG(total_cost)) AS INTEGER) FROM mv_repair_cost_def) AS среднее
FROM mv_repair_cost_def
WHERE total_cost > (SELECT AVG(total_cost) FROM mv_repair_cost_def)
ORDER BY total_cost DESC;

CREATE VIEW lr6_report_09 AS
SELECT vc.transport_kind AS вид, strftime('%Y-%m', u.record_date) AS месяц,
       COUNT(DISTINCT u.vehicle_id) AS ТС, SUM(u.period_mileage) AS пробег_км,
       ROUND(AVG(u.usage_intensity), 1) AS интенсивность_проц
FROM vehicle_usage u
JOIN vehicle v           ON v.vehicle_id = u.vehicle_id
JOIN vehicle_category vc ON vc.vehicle_category_id = v.vehicle_category_id
GROUP BY вид, месяц
ORDER BY вид, месяц;

CREATE VIEW lr6_report_10 AS
SELECT b.brigade_name AS бригада, e.full_name AS бригадир,
       COUNT(r.repair_id) AS ремонтов, SUM(r.work_volume) AS нормо_часов,
       SUM(r.repair_cost) AS стоимость,
       SUM(r.end_date IS NULL) AS в_работе
FROM repair r
JOIN brigade b  ON b.brigade_id = r.brigade_id
JOIN employee e ON e.employee_id = b.foreman_employee_id
WHERE r.start_date >= '2026-01-01'
GROUP BY b.brigade_id
HAVING COUNT(r.repair_id) >= 1
ORDER BY ремонтов DESC, стоимость DESC;

CREATE VIEW lr6_report_11 AS
SELECT vc.transport_kind AS вид, nt.node_type_name AS тип_узла,
       SUM(CASE WHEN ot.code = 'REPLACE' THEN u.quantity ELSE 0 END) AS заменено,
       SUM(CASE WHEN ot.code = 'REPAIR'  THEN u.quantity ELSE 0 END) AS отремонтировано,
       SUM(u.quantity) AS всего_операций
FROM repair_node_usage u
JOIN operation_type ot   ON ot.operation_type_id = u.operation_type_id
JOIN vehicle_node n      ON n.node_id = u.node_id
JOIN node_type nt        ON nt.node_type_id = n.node_type_id
JOIN repair r            ON r.repair_id = u.repair_id
JOIN vehicle v           ON v.vehicle_id = r.vehicle_id
JOIN vehicle_category vc ON vc.vehicle_category_id = v.vehicle_category_id
GROUP BY вид, тип_узла
ORDER BY вид, всего_операций DESC;

CREATE VIEW lr6_report_12 AS
SELECT ct.cargo_type_name AS тип_груза, COUNT(*) AS рейсов,
       ROUND(SUM(t.cargo_volume), 1) AS объем, ur.symbol AS ед,
       GROUP_CONCAT(DISTINCT v.registration_number) AS ТС
FROM cargo_transport t
JOIN vehicle v    ON v.vehicle_id = t.vehicle_id
JOIN cargo_type ct ON ct.cargo_type_id = v.cargo_type_id
JOIN unit_ref ur  ON ur.unit_id = t.volume_unit_id
WHERE t.transport_date >= '2026-01-01'
GROUP BY ct.cargo_type_name, ur.symbol
ORDER BY рейсов DESC;

CREATE VIEW lr6_report_13 AS
SELECT d.department_name AS подразделение, COUNT(*) AS работников,
       SUM(e.gender = 'М') AS муж, SUM(e.gender = 'Ж') AS жен,
       ROUND(AVG(e.work_experience_years), 1) AS средний_стаж
FROM work_book wb
JOIN employee e   ON e.employee_id = wb.employee_id
JOIN department d ON d.department_id = wb.department_id
WHERE wb.work_book_id = (SELECT MAX(w2.work_book_id) FROM work_book w2
                         WHERE w2.employee_id = wb.employee_id)
  AND wb.dismissal_date IS NULL
GROUP BY d.department_id
ORDER BY работников DESC;

CREATE VIEW lr6_report_14 AS
SELECT e.full_name AS Водитель, v.registration_number AS Госномер,
       a.start_date AS Закреплён_с, a.end_date AS Закреплён_по
FROM driver_vehicle_assignment a JOIN driver d USING (driver_id)
JOIN employee e USING (employee_id) JOIN vehicle v USING (vehicle_id)
ORDER BY e.full_name, a.start_date;

CREATE VIEW lr6_report_15 AS
SELECT v.registration_number AS Госномер, m.model_name AS Модель,
       v.received_date AS Поступление, v.writeoff_date AS Списание
FROM vehicle v JOIN vehicle_model m USING (model_id)
ORDER BY v.received_date, v.registration_number;

CREATE VIEW lr6_report_16 AS
SELECT b.brigade_name AS бригада, f.full_name AS бригадир,
       s.full_name AS сотрудник, 'Водитель' AS функция
FROM driver d JOIN employee s USING (employee_id)
JOIN brigade b ON b.brigade_id = d.brigade_id
LEFT JOIN employee f ON f.employee_id = b.foreman_employee_id
UNION ALL
SELECT b.brigade_name, f.full_name, s.full_name, 'Обслуживающий персонал'
FROM maintenance_staff m JOIN employee s USING (employee_id)
JOIN brigade b ON b.brigade_id = m.brigade_id
LEFT JOIN employee f ON f.employee_id = b.foreman_employee_id
ORDER BY бригада, сотрудник;

CREATE VIEW lr6_report_17 AS
SELECT e.full_name AS специалист, v.registration_number AS гос_номер,
       r.start_date AS начало_ремонта, wt.work_type_name AS работа,
       wp.work_volume AS объём, u.symbol AS ед_объёма,
       wp.hours_spent AS время, t.symbol AS ед_времени
FROM work_performance wp
JOIN maintenance_staff m USING (staff_id)
JOIN employee e USING (employee_id)
JOIN repair r USING (repair_id)
JOIN vehicle v USING (vehicle_id)
LEFT JOIN work_type wt ON wt.work_type_id = wp.work_type_id
LEFT JOIN unit_ref u ON u.unit_id = wp.volume_unit_id
LEFT JOIN unit_ref t ON t.unit_id = wp.time_unit_id
ORDER BY специалист, начало_ремонта;

CREATE VIEW lr6_report_18 AS
SELECT v.registration_number AS гос_номер, g.garage_name AS гараж,
       n.node_name AS узел, o.operation_name AS операция, u.symbol AS единица,
       SUM(ru.quantity) AS количество
FROM repair_node_usage ru
JOIN repair r USING (repair_id)
JOIN vehicle v USING (vehicle_id)
JOIN vehicle_node n USING (node_id)
LEFT JOIN garage g USING (garage_id)
LEFT JOIN unit_ref u USING (unit_id)
LEFT JOIN operation_type o USING (operation_type_id)
GROUP BY v.vehicle_id, g.garage_id, n.node_id, o.operation_type_id, u.unit_id
ORDER BY гараж, гос_номер, узел;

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
