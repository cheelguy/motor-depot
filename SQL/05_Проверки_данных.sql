-- Проверка вводимых данных: форматы текстовых полей, даты не из будущего, разумные пределы чисел.
-- Триггеры BEFORE INSERT и BEFORE UPDATE отменяют операцию через RAISE(ABORT, 'сообщение');
-- программа показывает это сообщение пользователю. Триггеры, а не CHECK, потому что правила
-- сравнивают даты с текущей датой и обращаются к другим таблицам, а CHECK этого не допускает.
-- Программа выполняет сценарий сама, если в базе ещё нет триггера trg_employee_valid_bi.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

DROP TRIGGER IF EXISTS trg_employee_valid_bi;
CREATE TRIGGER trg_employee_valid_bi BEFORE INSERT ON employee
BEGIN
  SELECT RAISE(ABORT, 'ФИО: только русские буквы, пробел и дефис, с заглавной буквы, без двойных пробелов') WHERE NOT (NEW.full_name NOT GLOB '*[^А-Яа-яЁё -]*' AND substr(NEW.full_name, 1, 1) GLOB '[А-ЯЁ]' AND instr(NEW.full_name, '  ') = 0 AND NEW.full_name = trim(NEW.full_name) AND length(NEW.full_name) <= 100);
  SELECT RAISE(ABORT, 'Дата рождения: укажите существующую дату не раньше 01.01.1940') WHERE NOT (NEW.birth_date IS NULL OR (date(NEW.birth_date) IS NOT NULL AND NEW.birth_date = date(NEW.birth_date) AND NEW.birth_date >= '1940-01-01'));
  SELECT RAISE(ABORT, 'Дата рождения: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.birth_date IS NULL OR NEW.birth_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата рождения: сотруднику должно быть не меньше 16 лет') WHERE NOT (NEW.birth_date IS NULL OR NEW.birth_date <= date('now', 'localtime', '-16 years'));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.house IS NULL OR (NEW.house GLOB '[1-9]*' AND length(NEW.house) <= 8 AND NEW.house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.building IS NULL OR (NEW.building GLOB '[1-9]*' AND length(NEW.building) <= 4 AND NEW.building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Квартира: только цифры, например 45') WHERE NOT (NEW.apartment IS NULL OR (NEW.apartment GLOB '[1-9]*' AND length(NEW.apartment) <= 4 AND NEW.apartment NOT GLOB '*[^0-9]*'));
  SELECT RAISE(ABORT, 'Стаж работы не может быть больше возраста сотрудника минус 14 лет') WHERE NOT (NEW.work_experience_years IS NULL OR NEW.birth_date IS NULL OR NEW.work_experience_years <= (julianday(date('now', 'localtime')) - julianday(NEW.birth_date)) / 365.25 - 14);
END;
DROP TRIGGER IF EXISTS trg_employee_valid_bu;
CREATE TRIGGER trg_employee_valid_bu BEFORE UPDATE ON employee
BEGIN
  SELECT RAISE(ABORT, 'ФИО: только русские буквы, пробел и дефис, с заглавной буквы, без двойных пробелов') WHERE NOT (NEW.full_name NOT GLOB '*[^А-Яа-яЁё -]*' AND substr(NEW.full_name, 1, 1) GLOB '[А-ЯЁ]' AND instr(NEW.full_name, '  ') = 0 AND NEW.full_name = trim(NEW.full_name) AND length(NEW.full_name) <= 100);
  SELECT RAISE(ABORT, 'Дата рождения: укажите существующую дату не раньше 01.01.1940') WHERE NOT (NEW.birth_date IS NULL OR (date(NEW.birth_date) IS NOT NULL AND NEW.birth_date = date(NEW.birth_date) AND NEW.birth_date >= '1940-01-01'));
  SELECT RAISE(ABORT, 'Дата рождения: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.birth_date IS NULL OR NEW.birth_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата рождения: сотруднику должно быть не меньше 16 лет') WHERE NOT (NEW.birth_date IS NULL OR NEW.birth_date <= date('now', 'localtime', '-16 years'));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.house IS NULL OR (NEW.house GLOB '[1-9]*' AND length(NEW.house) <= 8 AND NEW.house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.building IS NULL OR (NEW.building GLOB '[1-9]*' AND length(NEW.building) <= 4 AND NEW.building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Квартира: только цифры, например 45') WHERE NOT (NEW.apartment IS NULL OR (NEW.apartment GLOB '[1-9]*' AND length(NEW.apartment) <= 4 AND NEW.apartment NOT GLOB '*[^0-9]*'));
  SELECT RAISE(ABORT, 'Стаж работы не может быть больше возраста сотрудника минус 14 лет') WHERE NOT (NEW.work_experience_years IS NULL OR NEW.birth_date IS NULL OR NEW.work_experience_years <= (julianday(date('now', 'localtime')) - julianday(NEW.birth_date)) / 365.25 - 14);
END;

DROP TRIGGER IF EXISTS trg_work_book_valid_bi;
CREATE TRIGGER trg_work_book_valid_bi BEFORE INSERT ON work_book
BEGIN
  SELECT RAISE(ABORT, 'Дата приёма: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.hire_date IS NULL OR (date(NEW.hire_date) IS NOT NULL AND NEW.hire_date = date(NEW.hire_date) AND NEW.hire_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата приёма: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.hire_date IS NULL OR NEW.hire_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата события: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.event_date IS NULL OR (date(NEW.event_date) IS NOT NULL AND NEW.event_date = date(NEW.event_date) AND NEW.event_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата события: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.event_date IS NULL OR NEW.event_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата увольнения: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.dismissal_date IS NULL OR (date(NEW.dismissal_date) IS NOT NULL AND NEW.dismissal_date = date(NEW.dismissal_date) AND NEW.dismissal_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата увольнения: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.dismissal_date IS NULL OR NEW.dismissal_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата документа-основания: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.basis_document_date IS NULL OR (date(NEW.basis_document_date) IS NOT NULL AND NEW.basis_document_date = date(NEW.basis_document_date) AND NEW.basis_document_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата документа-основания: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.basis_document_date IS NULL OR NEW.basis_document_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата приёма: сотруднику на дату приёма должно быть не меньше 14 лет') WHERE NOT (NEW.hire_date >= (SELECT date(birth_date, '+14 years') FROM employee WHERE employee_id = NEW.employee_id) OR (SELECT birth_date FROM employee WHERE employee_id = NEW.employee_id) IS NULL);
  SELECT RAISE(ABORT, 'Номер документа-основания: не может быть пустым, начинаться или заканчиваться пробелом, длина до 30 символов') WHERE NOT (NEW.basis_document_number IS NULL OR (NEW.basis_document_number = trim(NEW.basis_document_number) AND length(NEW.basis_document_number) BETWEEN 1 AND 30 AND instr(NEW.basis_document_number, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_work_book_valid_bu;
CREATE TRIGGER trg_work_book_valid_bu BEFORE UPDATE ON work_book
BEGIN
  SELECT RAISE(ABORT, 'Дата приёма: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.hire_date IS NULL OR (date(NEW.hire_date) IS NOT NULL AND NEW.hire_date = date(NEW.hire_date) AND NEW.hire_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата приёма: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.hire_date IS NULL OR NEW.hire_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата события: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.event_date IS NULL OR (date(NEW.event_date) IS NOT NULL AND NEW.event_date = date(NEW.event_date) AND NEW.event_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата события: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.event_date IS NULL OR NEW.event_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата увольнения: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.dismissal_date IS NULL OR (date(NEW.dismissal_date) IS NOT NULL AND NEW.dismissal_date = date(NEW.dismissal_date) AND NEW.dismissal_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата увольнения: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.dismissal_date IS NULL OR NEW.dismissal_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата документа-основания: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.basis_document_date IS NULL OR (date(NEW.basis_document_date) IS NOT NULL AND NEW.basis_document_date = date(NEW.basis_document_date) AND NEW.basis_document_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата документа-основания: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.basis_document_date IS NULL OR NEW.basis_document_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата приёма: сотруднику на дату приёма должно быть не меньше 14 лет') WHERE NOT (NEW.hire_date >= (SELECT date(birth_date, '+14 years') FROM employee WHERE employee_id = NEW.employee_id) OR (SELECT birth_date FROM employee WHERE employee_id = NEW.employee_id) IS NULL);
  SELECT RAISE(ABORT, 'Номер документа-основания: не может быть пустым, начинаться или заканчиваться пробелом, длина до 30 символов') WHERE NOT (NEW.basis_document_number IS NULL OR (NEW.basis_document_number = trim(NEW.basis_document_number) AND length(NEW.basis_document_number) BETWEEN 1 AND 30 AND instr(NEW.basis_document_number, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_driver_valid_bi;
CREATE TRIGGER trg_driver_valid_bi BEFORE INSERT ON driver
BEGIN
  SELECT RAISE(ABORT, 'Водительский стаж не может быть больше возраста водителя минус 16 лет') WHERE NOT (NEW.driving_experience_years <= coalesce((SELECT (julianday(date('now', 'localtime')) - julianday(birth_date)) / 365.25 - 16 FROM employee WHERE employee_id = NEW.employee_id), 60));
END;
DROP TRIGGER IF EXISTS trg_driver_valid_bu;
CREATE TRIGGER trg_driver_valid_bu BEFORE UPDATE ON driver
BEGIN
  SELECT RAISE(ABORT, 'Водительский стаж не может быть больше возраста водителя минус 16 лет') WHERE NOT (NEW.driving_experience_years <= coalesce((SELECT (julianday(date('now', 'localtime')) - julianday(birth_date)) / 365.25 - 16 FROM employee WHERE employee_id = NEW.employee_id), 60));
END;

DROP TRIGGER IF EXISTS trg_garage_valid_bi;
CREATE TRIGGER trg_garage_valid_bi BEFORE INSERT ON garage
BEGIN
  SELECT RAISE(ABORT, 'Название гаража: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.garage_name IS NULL OR (NEW.garage_name = trim(NEW.garage_name) AND length(NEW.garage_name) BETWEEN 1 AND 200 AND instr(NEW.garage_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.house IS NULL OR (NEW.house GLOB '[1-9]*' AND length(NEW.house) <= 8 AND NEW.house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.building IS NULL OR (NEW.building GLOB '[1-9]*' AND length(NEW.building) <= 4 AND NEW.building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Индекс: ровно 6 цифр') WHERE NOT (NEW.postal_code IS NULL OR NEW.postal_code GLOB '[0-9][0-9][0-9][0-9][0-9][0-9]');
END;
DROP TRIGGER IF EXISTS trg_garage_valid_bu;
CREATE TRIGGER trg_garage_valid_bu BEFORE UPDATE ON garage
BEGIN
  SELECT RAISE(ABORT, 'Название гаража: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.garage_name IS NULL OR (NEW.garage_name = trim(NEW.garage_name) AND length(NEW.garage_name) BETWEEN 1 AND 200 AND instr(NEW.garage_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.house IS NULL OR (NEW.house GLOB '[1-9]*' AND length(NEW.house) <= 8 AND NEW.house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.building IS NULL OR (NEW.building GLOB '[1-9]*' AND length(NEW.building) <= 4 AND NEW.building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Индекс: ровно 6 цифр') WHERE NOT (NEW.postal_code IS NULL OR NEW.postal_code GLOB '[0-9][0-9][0-9][0-9][0-9][0-9]');
END;

DROP TRIGGER IF EXISTS trg_vehicle_valid_bi;
CREATE TRIGGER trg_vehicle_valid_bi BEFORE INSERT ON vehicle
BEGIN
  SELECT RAISE(ABORT, 'Цвет: только русские буквы, пробел и дефис') WHERE NOT (NEW.color IS NULL OR (NEW.color GLOB '[А-Яа-яЁё]*' AND NEW.color NOT GLOB '*[^А-Яа-яЁё -]*' AND length(NEW.color) <= 30));
  SELECT RAISE(ABORT, 'Номер двигателя: заглавные буквы, цифры, точка и дефис, от 5 до 30 символов') WHERE NOT (NEW.engine_number IS NULL OR (length(NEW.engine_number) BETWEEN 5 AND 30 AND NEW.engine_number NOT GLOB '*[^A-ZА-Яа-яЁё0-9.-]*'));
  SELECT RAISE(ABORT, 'Номер кузова (VIN): 17 латинских заглавных букв и цифр, без I, O и Q') WHERE NOT (NEW.body_number IS NULL OR (length(NEW.body_number) = 17 AND NEW.body_number NOT GLOB '*[^A-HJ-NPR-Z0-9]*'));
  SELECT RAISE(ABORT, 'Номер шасси: 17 латинских заглавных букв и цифр, без I, O и Q') WHERE NOT (NEW.chassis_number IS NULL OR (length(NEW.chassis_number) = 17 AND NEW.chassis_number NOT GLOB '*[^A-HJ-NPR-Z0-9]*'));
  SELECT RAISE(ABORT, 'Инвентарный номер: заглавные буквы, цифры и дефис, до 20 символов') WHERE NOT (length(NEW.inventory_number) BETWEEN 1 AND 20 AND NEW.inventory_number NOT GLOB '*[^A-ZА-Яа-яЁё0-9-]*');
  SELECT RAISE(ABORT, 'Дата выпуска: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.manufacture_date IS NULL OR (date(NEW.manufacture_date) IS NOT NULL AND NEW.manufacture_date = date(NEW.manufacture_date) AND NEW.manufacture_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата выпуска: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.manufacture_date IS NULL OR NEW.manufacture_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата поступления: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.received_date IS NULL OR (date(NEW.received_date) IS NOT NULL AND NEW.received_date = date(NEW.received_date) AND NEW.received_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата поступления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.received_date IS NULL OR NEW.received_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата списания: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.writeoff_date IS NULL OR (date(NEW.writeoff_date) IS NOT NULL AND NEW.writeoff_date = date(NEW.writeoff_date) AND NEW.writeoff_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата списания: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.writeoff_date IS NULL OR NEW.writeoff_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата капитального ремонта: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.last_overhaul_date IS NULL OR (date(NEW.last_overhaul_date) IS NOT NULL AND NEW.last_overhaul_date = date(NEW.last_overhaul_date) AND NEW.last_overhaul_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата капитального ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.last_overhaul_date IS NULL OR NEW.last_overhaul_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата списания не может быть раньше даты поступления') WHERE NOT (NEW.writeoff_date IS NULL OR NEW.writeoff_date >= NEW.received_date);
  SELECT RAISE(ABORT, 'Дата капитального ремонта не может быть раньше выпуска автомашины') WHERE NOT (NEW.last_overhaul_date IS NULL OR NEW.last_overhaul_date >= coalesce(NEW.manufacture_date, NEW.received_date));
  SELECT RAISE(ABORT, 'Пробег: не больше 3 000 000 км') WHERE NOT (NEW.current_mileage IS NULL OR NEW.current_mileage <= 3000000);
END;
DROP TRIGGER IF EXISTS trg_vehicle_valid_bu;
CREATE TRIGGER trg_vehicle_valid_bu BEFORE UPDATE ON vehicle
BEGIN
  SELECT RAISE(ABORT, 'Цвет: только русские буквы, пробел и дефис') WHERE NOT (NEW.color IS NULL OR (NEW.color GLOB '[А-Яа-яЁё]*' AND NEW.color NOT GLOB '*[^А-Яа-яЁё -]*' AND length(NEW.color) <= 30));
  SELECT RAISE(ABORT, 'Номер двигателя: заглавные буквы, цифры, точка и дефис, от 5 до 30 символов') WHERE NOT (NEW.engine_number IS NULL OR (length(NEW.engine_number) BETWEEN 5 AND 30 AND NEW.engine_number NOT GLOB '*[^A-ZА-Яа-яЁё0-9.-]*'));
  SELECT RAISE(ABORT, 'Номер кузова (VIN): 17 латинских заглавных букв и цифр, без I, O и Q') WHERE NOT (NEW.body_number IS NULL OR (length(NEW.body_number) = 17 AND NEW.body_number NOT GLOB '*[^A-HJ-NPR-Z0-9]*'));
  SELECT RAISE(ABORT, 'Номер шасси: 17 латинских заглавных букв и цифр, без I, O и Q') WHERE NOT (NEW.chassis_number IS NULL OR (length(NEW.chassis_number) = 17 AND NEW.chassis_number NOT GLOB '*[^A-HJ-NPR-Z0-9]*'));
  SELECT RAISE(ABORT, 'Инвентарный номер: заглавные буквы, цифры и дефис, до 20 символов') WHERE NOT (length(NEW.inventory_number) BETWEEN 1 AND 20 AND NEW.inventory_number NOT GLOB '*[^A-ZА-Яа-яЁё0-9-]*');
  SELECT RAISE(ABORT, 'Дата выпуска: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.manufacture_date IS NULL OR (date(NEW.manufacture_date) IS NOT NULL AND NEW.manufacture_date = date(NEW.manufacture_date) AND NEW.manufacture_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата выпуска: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.manufacture_date IS NULL OR NEW.manufacture_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата поступления: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.received_date IS NULL OR (date(NEW.received_date) IS NOT NULL AND NEW.received_date = date(NEW.received_date) AND NEW.received_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата поступления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.received_date IS NULL OR NEW.received_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата списания: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.writeoff_date IS NULL OR (date(NEW.writeoff_date) IS NOT NULL AND NEW.writeoff_date = date(NEW.writeoff_date) AND NEW.writeoff_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата списания: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.writeoff_date IS NULL OR NEW.writeoff_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата капитального ремонта: укажите существующую дату не раньше 01.01.1950') WHERE NOT (NEW.last_overhaul_date IS NULL OR (date(NEW.last_overhaul_date) IS NOT NULL AND NEW.last_overhaul_date = date(NEW.last_overhaul_date) AND NEW.last_overhaul_date >= '1950-01-01'));
  SELECT RAISE(ABORT, 'Дата капитального ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.last_overhaul_date IS NULL OR NEW.last_overhaul_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата списания не может быть раньше даты поступления') WHERE NOT (NEW.writeoff_date IS NULL OR NEW.writeoff_date >= NEW.received_date);
  SELECT RAISE(ABORT, 'Дата капитального ремонта не может быть раньше выпуска автомашины') WHERE NOT (NEW.last_overhaul_date IS NULL OR NEW.last_overhaul_date >= coalesce(NEW.manufacture_date, NEW.received_date));
  SELECT RAISE(ABORT, 'Пробег: не больше 3 000 000 км') WHERE NOT (NEW.current_mileage IS NULL OR NEW.current_mileage <= 3000000);
END;

DROP TRIGGER IF EXISTS trg_route_valid_bi;
CREATE TRIGGER trg_route_valid_bi BEFORE INSERT ON route
BEGIN
  SELECT RAISE(ABORT, 'Номер маршрута: цифры и, при необходимости, буква, например 36 или 45а') WHERE NOT (NEW.route_number GLOB '[1-9]*' AND length(NEW.route_number) <= 4 AND NEW.route_number NOT GLOB '*[^0-9А-Яа-яЁё]*');
  SELECT RAISE(ABORT, 'Название маршрута: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.route_name IS NULL OR (NEW.route_name = trim(NEW.route_name) AND length(NEW.route_name) BETWEEN 1 AND 200 AND instr(NEW.route_name, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_route_valid_bu;
CREATE TRIGGER trg_route_valid_bu BEFORE UPDATE ON route
BEGIN
  SELECT RAISE(ABORT, 'Номер маршрута: цифры и, при необходимости, буква, например 36 или 45а') WHERE NOT (NEW.route_number GLOB '[1-9]*' AND length(NEW.route_number) <= 4 AND NEW.route_number NOT GLOB '*[^0-9А-Яа-яЁё]*');
  SELECT RAISE(ABORT, 'Название маршрута: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.route_name IS NULL OR (NEW.route_name = trim(NEW.route_name) AND length(NEW.route_name) BETWEEN 1 AND 200 AND instr(NEW.route_name, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_passenger_flow_valid_bi;
CREATE TRIGGER trg_passenger_flow_valid_bi BEFORE INSERT ON passenger_flow
BEGIN
  SELECT RAISE(ABORT, 'Дата учёта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.record_date IS NULL OR (date(NEW.record_date) IS NOT NULL AND NEW.record_date = date(NEW.record_date) AND NEW.record_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Число пассажиров за день: не больше 100 000') WHERE NOT (NEW.passengers_count IS NULL OR NEW.passengers_count <= 100000);
END;
DROP TRIGGER IF EXISTS trg_passenger_flow_valid_bu;
CREATE TRIGGER trg_passenger_flow_valid_bu BEFORE UPDATE ON passenger_flow
BEGIN
  SELECT RAISE(ABORT, 'Дата учёта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.record_date IS NULL OR (date(NEW.record_date) IS NOT NULL AND NEW.record_date = date(NEW.record_date) AND NEW.record_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Число пассажиров за день: не больше 100 000') WHERE NOT (NEW.passengers_count IS NULL OR NEW.passengers_count <= 100000);
END;

DROP TRIGGER IF EXISTS trg_vehicle_usage_valid_bi;
CREATE TRIGGER trg_vehicle_usage_valid_bi BEFORE INSERT ON vehicle_usage
BEGIN
  SELECT RAISE(ABORT, 'Дата учёта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.record_date IS NULL OR (date(NEW.record_date) IS NOT NULL AND NEW.record_date = date(NEW.record_date) AND NEW.record_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Пробег за период: не больше 50 000 км') WHERE NOT (NEW.period_mileage IS NULL OR NEW.period_mileage <= 50000);
  SELECT RAISE(ABORT, 'Показание одометра: не больше 3 000 000 км') WHERE NOT (NEW.odometer_reading IS NULL OR NEW.odometer_reading <= 3000000);
END;
DROP TRIGGER IF EXISTS trg_vehicle_usage_valid_bu;
CREATE TRIGGER trg_vehicle_usage_valid_bu BEFORE UPDATE ON vehicle_usage
BEGIN
  SELECT RAISE(ABORT, 'Дата учёта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.record_date IS NULL OR (date(NEW.record_date) IS NOT NULL AND NEW.record_date = date(NEW.record_date) AND NEW.record_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата учёта: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.record_date IS NULL OR NEW.record_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Пробег за период: не больше 50 000 км') WHERE NOT (NEW.period_mileage IS NULL OR NEW.period_mileage <= 50000);
  SELECT RAISE(ABORT, 'Показание одометра: не больше 3 000 000 км') WHERE NOT (NEW.odometer_reading IS NULL OR NEW.odometer_reading <= 3000000);
END;

DROP TRIGGER IF EXISTS trg_cargo_transport_valid_bi;
CREATE TRIGGER trg_cargo_transport_valid_bi BEFORE INSERT ON cargo_transport
BEGIN
  SELECT RAISE(ABORT, 'Дата перевозки: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.transport_date IS NULL OR (date(NEW.transport_date) IS NOT NULL AND NEW.transport_date = date(NEW.transport_date) AND NEW.transport_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата перевозки: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.transport_date IS NULL OR NEW.transport_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата перевозки: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.transport_date IS NULL OR NEW.transport_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Объём груза: не больше 100 000') WHERE NOT (NEW.cargo_volume IS NULL OR NEW.cargo_volume <= 100000);
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.origin_house IS NULL OR (NEW.origin_house GLOB '[1-9]*' AND length(NEW.origin_house) <= 8 AND NEW.origin_house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.origin_building IS NULL OR (NEW.origin_building GLOB '[1-9]*' AND length(NEW.origin_building) <= 4 AND NEW.origin_building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.destination_house IS NULL OR (NEW.destination_house GLOB '[1-9]*' AND length(NEW.destination_house) <= 8 AND NEW.destination_house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.destination_building IS NULL OR (NEW.destination_building GLOB '[1-9]*' AND length(NEW.destination_building) <= 4 AND NEW.destination_building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
END;
DROP TRIGGER IF EXISTS trg_cargo_transport_valid_bu;
CREATE TRIGGER trg_cargo_transport_valid_bu BEFORE UPDATE ON cargo_transport
BEGIN
  SELECT RAISE(ABORT, 'Дата перевозки: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.transport_date IS NULL OR (date(NEW.transport_date) IS NOT NULL AND NEW.transport_date = date(NEW.transport_date) AND NEW.transport_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата перевозки: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.transport_date IS NULL OR NEW.transport_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата перевозки: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.transport_date IS NULL OR NEW.transport_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Объём груза: не больше 100 000') WHERE NOT (NEW.cargo_volume IS NULL OR NEW.cargo_volume <= 100000);
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.origin_house IS NULL OR (NEW.origin_house GLOB '[1-9]*' AND length(NEW.origin_house) <= 8 AND NEW.origin_house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.origin_building IS NULL OR (NEW.origin_building GLOB '[1-9]*' AND length(NEW.origin_building) <= 4 AND NEW.origin_building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
  SELECT RAISE(ABORT, 'Дом: номер начинается с цифры, допустимы цифры, буква и /, например 12а или 5/1') WHERE NOT (NEW.destination_house IS NULL OR (NEW.destination_house GLOB '[1-9]*' AND length(NEW.destination_house) <= 8 AND NEW.destination_house NOT GLOB '*[^0-9А-Яа-яЁё/]*'));
  SELECT RAISE(ABORT, 'Корпус: цифры и буква, например 2 или 2а') WHERE NOT (NEW.destination_building IS NULL OR (NEW.destination_building GLOB '[1-9]*' AND length(NEW.destination_building) <= 4 AND NEW.destination_building NOT GLOB '*[^0-9А-Яа-яЁё]*'));
END;

DROP TRIGGER IF EXISTS trg_repair_valid_bi;
CREATE TRIGGER trg_repair_valid_bi BEFORE INSERT ON repair
BEGIN
  SELECT RAISE(ABORT, 'Дата начала ремонта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания ремонта: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала ремонта: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Стоимость ремонта: не больше 10 000 000 руб.') WHERE NOT (NEW.repair_cost IS NULL OR NEW.repair_cost <= 10000000);
END;
DROP TRIGGER IF EXISTS trg_repair_valid_bu;
CREATE TRIGGER trg_repair_valid_bu BEFORE UPDATE ON repair
BEGIN
  SELECT RAISE(ABORT, 'Дата начала ремонта: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания ремонта: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания ремонта: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала ремонта: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
  SELECT RAISE(ABORT, 'Стоимость ремонта: не больше 10 000 000 руб.') WHERE NOT (NEW.repair_cost IS NULL OR NEW.repair_cost <= 10000000);
END;

DROP TRIGGER IF EXISTS trg_work_performance_valid_bi;
CREATE TRIGGER trg_work_performance_valid_bi BEFORE INSERT ON work_performance
BEGIN
  SELECT RAISE(ABORT, 'Затраченное время: не больше 1 000 ч') WHERE NOT (NEW.hours_spent IS NULL OR NEW.hours_spent <= 1000);
  SELECT RAISE(ABORT, 'Объём работ: не больше 100 000') WHERE NOT (NEW.work_volume IS NULL OR NEW.work_volume <= 100000);
END;
DROP TRIGGER IF EXISTS trg_work_performance_valid_bu;
CREATE TRIGGER trg_work_performance_valid_bu BEFORE UPDATE ON work_performance
BEGIN
  SELECT RAISE(ABORT, 'Затраченное время: не больше 1 000 ч') WHERE NOT (NEW.hours_spent IS NULL OR NEW.hours_spent <= 1000);
  SELECT RAISE(ABORT, 'Объём работ: не больше 100 000') WHERE NOT (NEW.work_volume IS NULL OR NEW.work_volume <= 100000);
END;

DROP TRIGGER IF EXISTS trg_repair_node_usage_valid_bi;
CREATE TRIGGER trg_repair_node_usage_valid_bi BEFORE INSERT ON repair_node_usage
BEGIN
  SELECT RAISE(ABORT, 'Количество узлов: не больше 1 000') WHERE NOT (NEW.quantity IS NULL OR NEW.quantity <= 1000);
END;
DROP TRIGGER IF EXISTS trg_repair_node_usage_valid_bu;
CREATE TRIGGER trg_repair_node_usage_valid_bu BEFORE UPDATE ON repair_node_usage
BEGIN
  SELECT RAISE(ABORT, 'Количество узлов: не больше 1 000') WHERE NOT (NEW.quantity IS NULL OR NEW.quantity <= 1000);
END;

DROP TRIGGER IF EXISTS trg_driver_vehicle_assignment_valid_bi;
CREATE TRIGGER trg_driver_vehicle_assignment_valid_bi BEFORE INSERT ON driver_vehicle_assignment
BEGIN
  SELECT RAISE(ABORT, 'Дата начала закрепления: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала закрепления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания закрепления: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания закрепления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала закрепления: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
END;
DROP TRIGGER IF EXISTS trg_driver_vehicle_assignment_valid_bu;
CREATE TRIGGER trg_driver_vehicle_assignment_valid_bu BEFORE UPDATE ON driver_vehicle_assignment
BEGIN
  SELECT RAISE(ABORT, 'Дата начала закрепления: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала закрепления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания закрепления: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания закрепления: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала закрепления: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
END;

DROP TRIGGER IF EXISTS trg_vehicle_route_assignment_valid_bi;
CREATE TRIGGER trg_vehicle_route_assignment_valid_bi BEFORE INSERT ON vehicle_route_assignment
BEGIN
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания назначения на маршрут: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания назначения на маршрут: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
END;
DROP TRIGGER IF EXISTS trg_vehicle_route_assignment_valid_bu;
CREATE TRIGGER trg_vehicle_route_assignment_valid_bu BEFORE UPDATE ON vehicle_route_assignment
BEGIN
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: укажите существующую дату не раньше 01.01.2000') WHERE NOT (NEW.start_date IS NULL OR (date(NEW.start_date) IS NOT NULL AND NEW.start_date = date(NEW.start_date) AND NEW.start_date >= '2000-01-01'));
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата окончания назначения на маршрут: укажите существующую дату не раньше 01.01.1900') WHERE NOT (NEW.end_date IS NULL OR (date(NEW.end_date) IS NOT NULL AND NEW.end_date = date(NEW.end_date) AND NEW.end_date >= '1900-01-01'));
  SELECT RAISE(ABORT, 'Дата окончания назначения на маршрут: дата не может быть позже сегодняшнего дня') WHERE NOT (NEW.end_date IS NULL OR NEW.end_date <= date('now', 'localtime'));
  SELECT RAISE(ABORT, 'Дата начала назначения на маршрут: дата не может быть раньше поступления автомашины на предприятие') WHERE NOT (NEW.start_date IS NULL OR NEW.start_date >= (SELECT received_date FROM vehicle WHERE vehicle_id = NEW.vehicle_id));
END;

DROP TRIGGER IF EXISTS trg_brigade_valid_bi;
CREATE TRIGGER trg_brigade_valid_bi BEFORE INSERT ON brigade
BEGIN
  SELECT RAISE(ABORT, 'Название бригады: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.brigade_name IS NULL OR (NEW.brigade_name = trim(NEW.brigade_name) AND length(NEW.brigade_name) BETWEEN 1 AND 200 AND instr(NEW.brigade_name, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_brigade_valid_bu;
CREATE TRIGGER trg_brigade_valid_bu BEFORE UPDATE ON brigade
BEGIN
  SELECT RAISE(ABORT, 'Название бригады: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.brigade_name IS NULL OR (NEW.brigade_name = trim(NEW.brigade_name) AND length(NEW.brigade_name) BETWEEN 1 AND 200 AND instr(NEW.brigade_name, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_street_valid_bi;
CREATE TRIGGER trg_street_valid_bi BEFORE INSERT ON street
BEGIN
  SELECT RAISE(ABORT, 'Улица: русские буквы, цифры, пробел, точка и дефис') WHERE NOT (NEW.street_name NOT GLOB '*[^А-Яа-яЁё0-9 .-]*');
  SELECT RAISE(ABORT, 'Название улицы: не может быть пустым, начинаться или заканчиваться пробелом, длина до 100 символов') WHERE NOT (NEW.street_name IS NULL OR (NEW.street_name = trim(NEW.street_name) AND length(NEW.street_name) BETWEEN 1 AND 100 AND instr(NEW.street_name, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_street_valid_bu;
CREATE TRIGGER trg_street_valid_bu BEFORE UPDATE ON street
BEGIN
  SELECT RAISE(ABORT, 'Улица: русские буквы, цифры, пробел, точка и дефис') WHERE NOT (NEW.street_name NOT GLOB '*[^А-Яа-яЁё0-9 .-]*');
  SELECT RAISE(ABORT, 'Название улицы: не может быть пустым, начинаться или заканчиваться пробелом, длина до 100 символов') WHERE NOT (NEW.street_name IS NULL OR (NEW.street_name = trim(NEW.street_name) AND length(NEW.street_name) BETWEEN 1 AND 100 AND instr(NEW.street_name, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_app_user_valid_bi;
CREATE TRIGGER trg_app_user_valid_bi BEFORE INSERT ON app_user
BEGIN
  SELECT RAISE(ABORT, 'Логин: строчные латинские буквы, цифры и подчёркивание, от 3 до 32 символов, начинается с буквы') WHERE NOT (length(NEW.login) BETWEEN 3 AND 32 AND NEW.login GLOB '[a-z]*' AND NEW.login NOT GLOB '*[^a-z0-9_]*');
END;
DROP TRIGGER IF EXISTS trg_app_user_valid_bu;
CREATE TRIGGER trg_app_user_valid_bu BEFORE UPDATE ON app_user
BEGIN
  SELECT RAISE(ABORT, 'Логин: строчные латинские буквы, цифры и подчёркивание, от 3 до 32 символов, начинается с буквы') WHERE NOT (length(NEW.login) BETWEEN 3 AND 32 AND NEW.login GLOB '[a-z]*' AND NEW.login NOT GLOB '*[^a-z0-9_]*');
END;

DROP TRIGGER IF EXISTS trg_vehicle_model_valid_bi;
CREATE TRIGGER trg_vehicle_model_valid_bi BEFORE INSERT ON vehicle_model
BEGIN
  SELECT RAISE(ABORT, 'Модель: не может быть пустым, начинаться или заканчиваться пробелом, длина до 100 символов') WHERE NOT (NEW.model_name IS NULL OR (NEW.model_name = trim(NEW.model_name) AND length(NEW.model_name) BETWEEN 1 AND 100 AND instr(NEW.model_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Год начала выпуска не может быть больше текущего') WHERE NOT (NEW.year_from IS NULL OR NEW.year_from <= CAST(strftime('%Y', 'now', 'localtime') AS INTEGER));
  SELECT RAISE(ABORT, 'Год окончания выпуска не может быть больше текущего') WHERE NOT (NEW.year_to IS NULL OR NEW.year_to <= CAST(strftime('%Y', 'now', 'localtime') AS INTEGER));
END;
DROP TRIGGER IF EXISTS trg_vehicle_model_valid_bu;
CREATE TRIGGER trg_vehicle_model_valid_bu BEFORE UPDATE ON vehicle_model
BEGIN
  SELECT RAISE(ABORT, 'Модель: не может быть пустым, начинаться или заканчиваться пробелом, длина до 100 символов') WHERE NOT (NEW.model_name IS NULL OR (NEW.model_name = trim(NEW.model_name) AND length(NEW.model_name) BETWEEN 1 AND 100 AND instr(NEW.model_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Год начала выпуска не может быть больше текущего') WHERE NOT (NEW.year_from IS NULL OR NEW.year_from <= CAST(strftime('%Y', 'now', 'localtime') AS INTEGER));
  SELECT RAISE(ABORT, 'Год окончания выпуска не может быть больше текущего') WHERE NOT (NEW.year_to IS NULL OR NEW.year_to <= CAST(strftime('%Y', 'now', 'localtime') AS INTEGER));
END;

DROP TRIGGER IF EXISTS trg_cargo_type_valid_bi;
CREATE TRIGGER trg_cargo_type_valid_bi BEFORE INSERT ON cargo_type
BEGIN
  SELECT RAISE(ABORT, 'Тип груза: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.cargo_type_name IS NULL OR (NEW.cargo_type_name = trim(NEW.cargo_type_name) AND length(NEW.cargo_type_name) BETWEEN 1 AND 200 AND instr(NEW.cargo_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_cargo_type_valid_bu;
CREATE TRIGGER trg_cargo_type_valid_bu BEFORE UPDATE ON cargo_type
BEGIN
  SELECT RAISE(ABORT, 'Тип груза: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.cargo_type_name IS NULL OR (NEW.cargo_type_name = trim(NEW.cargo_type_name) AND length(NEW.cargo_type_name) BETWEEN 1 AND 200 AND instr(NEW.cargo_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_department_valid_bi;
CREATE TRIGGER trg_department_valid_bi BEFORE INSERT ON department
BEGIN
  SELECT RAISE(ABORT, 'Подразделение: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.department_name IS NULL OR (NEW.department_name = trim(NEW.department_name) AND length(NEW.department_name) BETWEEN 1 AND 200 AND instr(NEW.department_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_department_valid_bu;
CREATE TRIGGER trg_department_valid_bu BEFORE UPDATE ON department
BEGIN
  SELECT RAISE(ABORT, 'Подразделение: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.department_name IS NULL OR (NEW.department_name = trim(NEW.department_name) AND length(NEW.department_name) BETWEEN 1 AND 200 AND instr(NEW.department_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_driver_license_category_valid_bi;
CREATE TRIGGER trg_driver_license_category_valid_bi BEFORE INSERT ON driver_license_category
BEGIN
  SELECT RAISE(ABORT, 'Категория: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.category_name IS NULL OR (NEW.category_name = trim(NEW.category_name) AND length(NEW.category_name) BETWEEN 1 AND 200 AND instr(NEW.category_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_driver_license_category_valid_bu;
CREATE TRIGGER trg_driver_license_category_valid_bu BEFORE UPDATE ON driver_license_category
BEGIN
  SELECT RAISE(ABORT, 'Категория: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.category_name IS NULL OR (NEW.category_name = trim(NEW.category_name) AND length(NEW.category_name) BETWEEN 1 AND 200 AND instr(NEW.category_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_node_type_valid_bi;
CREATE TRIGGER trg_node_type_valid_bi BEFORE INSERT ON node_type
BEGIN
  SELECT RAISE(ABORT, 'Тип узла: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.node_type_name IS NULL OR (NEW.node_type_name = trim(NEW.node_type_name) AND length(NEW.node_type_name) BETWEEN 1 AND 200 AND instr(NEW.node_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_node_type_valid_bu;
CREATE TRIGGER trg_node_type_valid_bu BEFORE UPDATE ON node_type
BEGIN
  SELECT RAISE(ABORT, 'Тип узла: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.node_type_name IS NULL OR (NEW.node_type_name = trim(NEW.node_type_name) AND length(NEW.node_type_name) BETWEEN 1 AND 200 AND instr(NEW.node_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_operation_type_valid_bi;
CREATE TRIGGER trg_operation_type_valid_bi BEFORE INSERT ON operation_type
BEGIN
  SELECT RAISE(ABORT, 'Операция: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.operation_name IS NULL OR (NEW.operation_name = trim(NEW.operation_name) AND length(NEW.operation_name) BETWEEN 1 AND 200 AND instr(NEW.operation_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_operation_type_valid_bu;
CREATE TRIGGER trg_operation_type_valid_bu BEFORE UPDATE ON operation_type
BEGIN
  SELECT RAISE(ABORT, 'Операция: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.operation_name IS NULL OR (NEW.operation_name = trim(NEW.operation_name) AND length(NEW.operation_name) BETWEEN 1 AND 200 AND instr(NEW.operation_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_personnel_document_type_valid_bi;
CREATE TRIGGER trg_personnel_document_type_valid_bi BEFORE INSERT ON personnel_document_type
BEGIN
  SELECT RAISE(ABORT, 'Вид документа: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.document_type_name IS NULL OR (NEW.document_type_name = trim(NEW.document_type_name) AND length(NEW.document_type_name) BETWEEN 1 AND 200 AND instr(NEW.document_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_personnel_document_type_valid_bu;
CREATE TRIGGER trg_personnel_document_type_valid_bu BEFORE UPDATE ON personnel_document_type
BEGIN
  SELECT RAISE(ABORT, 'Вид документа: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.document_type_name IS NULL OR (NEW.document_type_name = trim(NEW.document_type_name) AND length(NEW.document_type_name) BETWEEN 1 AND 200 AND instr(NEW.document_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_personnel_event_type_valid_bi;
CREATE TRIGGER trg_personnel_event_type_valid_bi BEFORE INSERT ON personnel_event_type
BEGIN
  SELECT RAISE(ABORT, 'Кадровое событие: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.event_type_name IS NULL OR (NEW.event_type_name = trim(NEW.event_type_name) AND length(NEW.event_type_name) BETWEEN 1 AND 200 AND instr(NEW.event_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_personnel_event_type_valid_bu;
CREATE TRIGGER trg_personnel_event_type_valid_bu BEFORE UPDATE ON personnel_event_type
BEGIN
  SELECT RAISE(ABORT, 'Кадровое событие: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.event_type_name IS NULL OR (NEW.event_type_name = trim(NEW.event_type_name) AND length(NEW.event_type_name) BETWEEN 1 AND 200 AND instr(NEW.event_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_position_ref_valid_bi;
CREATE TRIGGER trg_position_ref_valid_bi BEFORE INSERT ON position_ref
BEGIN
  SELECT RAISE(ABORT, 'Должность: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.position_name IS NULL OR (NEW.position_name = trim(NEW.position_name) AND length(NEW.position_name) BETWEEN 1 AND 200 AND instr(NEW.position_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.ok016_code IS NULL OR (length(NEW.ok016_code) BETWEEN 1 AND 30 AND NEW.ok016_code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_position_ref_valid_bu;
CREATE TRIGGER trg_position_ref_valid_bu BEFORE UPDATE ON position_ref
BEGIN
  SELECT RAISE(ABORT, 'Должность: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.position_name IS NULL OR (NEW.position_name = trim(NEW.position_name) AND length(NEW.position_name) BETWEEN 1 AND 200 AND instr(NEW.position_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.ok016_code IS NULL OR (length(NEW.ok016_code) BETWEEN 1 AND 30 AND NEW.ok016_code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_profession_ref_valid_bi;
CREATE TRIGGER trg_profession_ref_valid_bi BEFORE INSERT ON profession_ref
BEGIN
  SELECT RAISE(ABORT, 'Профессия: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.profession_name IS NULL OR (NEW.profession_name = trim(NEW.profession_name) AND length(NEW.profession_name) BETWEEN 1 AND 200 AND instr(NEW.profession_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_profession_ref_valid_bu;
CREATE TRIGGER trg_profession_ref_valid_bu BEFORE UPDATE ON profession_ref
BEGIN
  SELECT RAISE(ABORT, 'Профессия: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.profession_name IS NULL OR (NEW.profession_name = trim(NEW.profession_name) AND length(NEW.profession_name) BETWEEN 1 AND 200 AND instr(NEW.profession_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_qualification_ref_valid_bi;
CREATE TRIGGER trg_qualification_ref_valid_bi BEFORE INSERT ON qualification_ref
BEGIN
  SELECT RAISE(ABORT, 'Квалификация: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.qualification_name IS NULL OR (NEW.qualification_name = trim(NEW.qualification_name) AND length(NEW.qualification_name) BETWEEN 1 AND 200 AND instr(NEW.qualification_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_qualification_ref_valid_bu;
CREATE TRIGGER trg_qualification_ref_valid_bu BEFORE UPDATE ON qualification_ref
BEGIN
  SELECT RAISE(ABORT, 'Квалификация: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.qualification_name IS NULL OR (NEW.qualification_name = trim(NEW.qualification_name) AND length(NEW.qualification_name) BETWEEN 1 AND 200 AND instr(NEW.qualification_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_specialty_ref_valid_bi;
CREATE TRIGGER trg_specialty_ref_valid_bi BEFORE INSERT ON specialty_ref
BEGIN
  SELECT RAISE(ABORT, 'Специальность: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.specialty_name IS NULL OR (NEW.specialty_name = trim(NEW.specialty_name) AND length(NEW.specialty_name) BETWEEN 1 AND 200 AND instr(NEW.specialty_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_specialty_ref_valid_bu;
CREATE TRIGGER trg_specialty_ref_valid_bu BEFORE UPDATE ON specialty_ref
BEGIN
  SELECT RAISE(ABORT, 'Специальность: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.specialty_name IS NULL OR (NEW.specialty_name = trim(NEW.specialty_name) AND length(NEW.specialty_name) BETWEEN 1 AND 200 AND instr(NEW.specialty_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_termination_reason_valid_bi;
CREATE TRIGGER trg_termination_reason_valid_bi BEFORE INSERT ON termination_reason
BEGIN
  SELECT RAISE(ABORT, 'Причина увольнения: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.reason_name IS NULL OR (NEW.reason_name = trim(NEW.reason_name) AND length(NEW.reason_name) BETWEEN 1 AND 200 AND instr(NEW.reason_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_termination_reason_valid_bu;
CREATE TRIGGER trg_termination_reason_valid_bu BEFORE UPDATE ON termination_reason
BEGIN
  SELECT RAISE(ABORT, 'Причина увольнения: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.reason_name IS NULL OR (NEW.reason_name = trim(NEW.reason_name) AND length(NEW.reason_name) BETWEEN 1 AND 200 AND instr(NEW.reason_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_unit_ref_valid_bi;
CREATE TRIGGER trg_unit_ref_valid_bi BEFORE INSERT ON unit_ref
BEGIN
  SELECT RAISE(ABORT, 'Единица измерения: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.unit_name IS NULL OR (NEW.unit_name = trim(NEW.unit_name) AND length(NEW.unit_name) BETWEEN 1 AND 200 AND instr(NEW.unit_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Обозначение: не может быть пустым, начинаться или заканчиваться пробелом, длина до 10 символов') WHERE NOT (NEW.symbol IS NULL OR (NEW.symbol = trim(NEW.symbol) AND length(NEW.symbol) BETWEEN 1 AND 10 AND instr(NEW.symbol, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_unit_ref_valid_bu;
CREATE TRIGGER trg_unit_ref_valid_bu BEFORE UPDATE ON unit_ref
BEGIN
  SELECT RAISE(ABORT, 'Единица измерения: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.unit_name IS NULL OR (NEW.unit_name = trim(NEW.unit_name) AND length(NEW.unit_name) BETWEEN 1 AND 200 AND instr(NEW.unit_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Обозначение: не может быть пустым, начинаться или заканчиваться пробелом, длина до 10 символов') WHERE NOT (NEW.symbol IS NULL OR (NEW.symbol = trim(NEW.symbol) AND length(NEW.symbol) BETWEEN 1 AND 10 AND instr(NEW.symbol, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_vehicle_category_valid_bi;
CREATE TRIGGER trg_vehicle_category_valid_bi BEFORE INSERT ON vehicle_category
BEGIN
  SELECT RAISE(ABORT, 'Категория: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.category_name IS NULL OR (NEW.category_name = trim(NEW.category_name) AND length(NEW.category_name) BETWEEN 1 AND 200 AND instr(NEW.category_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_vehicle_category_valid_bu;
CREATE TRIGGER trg_vehicle_category_valid_bu BEFORE UPDATE ON vehicle_category
BEGIN
  SELECT RAISE(ABORT, 'Категория: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.category_name IS NULL OR (NEW.category_name = trim(NEW.category_name) AND length(NEW.category_name) BETWEEN 1 AND 200 AND instr(NEW.category_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_vehicle_make_valid_bi;
CREATE TRIGGER trg_vehicle_make_valid_bi BEFORE INSERT ON vehicle_make
BEGIN
  SELECT RAISE(ABORT, 'Марка: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.make_name IS NULL OR (NEW.make_name = trim(NEW.make_name) AND length(NEW.make_name) BETWEEN 1 AND 200 AND instr(NEW.make_name, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_vehicle_make_valid_bu;
CREATE TRIGGER trg_vehicle_make_valid_bu BEFORE UPDATE ON vehicle_make
BEGIN
  SELECT RAISE(ABORT, 'Марка: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.make_name IS NULL OR (NEW.make_name = trim(NEW.make_name) AND length(NEW.make_name) BETWEEN 1 AND 200 AND instr(NEW.make_name, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_vehicle_node_valid_bi;
CREATE TRIGGER trg_vehicle_node_valid_bi BEFORE INSERT ON vehicle_node
BEGIN
  SELECT RAISE(ABORT, 'Узел: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.node_name IS NULL OR (NEW.node_name = trim(NEW.node_name) AND length(NEW.node_name) BETWEEN 1 AND 200 AND instr(NEW.node_name, '  ') = 0));
END;
DROP TRIGGER IF EXISTS trg_vehicle_node_valid_bu;
CREATE TRIGGER trg_vehicle_node_valid_bu BEFORE UPDATE ON vehicle_node
BEGIN
  SELECT RAISE(ABORT, 'Узел: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.node_name IS NULL OR (NEW.node_name = trim(NEW.node_name) AND length(NEW.node_name) BETWEEN 1 AND 200 AND instr(NEW.node_name, '  ') = 0));
END;

DROP TRIGGER IF EXISTS trg_vehicle_state_valid_bi;
CREATE TRIGGER trg_vehicle_state_valid_bi BEFORE INSERT ON vehicle_state
BEGIN
  SELECT RAISE(ABORT, 'Состояние: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.state_name IS NULL OR (NEW.state_name = trim(NEW.state_name) AND length(NEW.state_name) BETWEEN 1 AND 200 AND instr(NEW.state_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_vehicle_state_valid_bu;
CREATE TRIGGER trg_vehicle_state_valid_bu BEFORE UPDATE ON vehicle_state
BEGIN
  SELECT RAISE(ABORT, 'Состояние: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.state_name IS NULL OR (NEW.state_name = trim(NEW.state_name) AND length(NEW.state_name) BETWEEN 1 AND 200 AND instr(NEW.state_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

DROP TRIGGER IF EXISTS trg_work_type_valid_bi;
CREATE TRIGGER trg_work_type_valid_bi BEFORE INSERT ON work_type
BEGIN
  SELECT RAISE(ABORT, 'Вид работ: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.work_type_name IS NULL OR (NEW.work_type_name = trim(NEW.work_type_name) AND length(NEW.work_type_name) BETWEEN 1 AND 200 AND instr(NEW.work_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;
DROP TRIGGER IF EXISTS trg_work_type_valid_bu;
CREATE TRIGGER trg_work_type_valid_bu BEFORE UPDATE ON work_type
BEGIN
  SELECT RAISE(ABORT, 'Вид работ: не может быть пустым, начинаться или заканчиваться пробелом, длина до 200 символов') WHERE NOT (NEW.work_type_name IS NULL OR (NEW.work_type_name = trim(NEW.work_type_name) AND length(NEW.work_type_name) BETWEEN 1 AND 200 AND instr(NEW.work_type_name, '  ') = 0));
  SELECT RAISE(ABORT, 'Код: буквы, цифры, точка, подчёркивание и дефис без пробелов, до 30 символов') WHERE NOT (NEW.code IS NULL OR (length(NEW.code) BETWEEN 1 AND 30 AND NEW.code NOT GLOB '*[^A-Za-zА-Яа-яЁё0-9._-]*'));
END;

COMMIT;
