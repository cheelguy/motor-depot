-- Выходные документы варианта 2. Запросы ЛР5 и дополнительные отчёты.

BEGIN;

-- Исправные автобусы и их маршруты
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

-- Исправные автобусы без водителя
CREATE VIEW lr6_report_02 AS
SELECT b.reg_number AS гос_номер, vm.model_name AS модель,
       b.received AS поступил, g.garage_name AS гараж
FROM v_bus_serviceable b
JOIN vehicle_model vm ON vm.model_id = b.model_id
JOIN garage g ON g.garage_id = b.garage_id
WHERE NOT EXISTS (SELECT 1 FROM driver_vehicle_assignment a
                  WHERE a.vehicle_id = b.vehicle_id AND a.end_date IS NULL);

-- Пассажирский транспорт по гаражам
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

-- Загрузка маршрутов за октябрь 2026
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

-- Затраты на ремонт по категориям ТС
CREATE VIEW lr6_report_06 AS
SELECT category_name AS категория, SUM(repair_count) AS ремонтов,
       SUM(total_cost) AS затраты,
       ROUND(100.0 * SUM(total_cost) / SUM(SUM(total_cost)) OVER (), 1) AS доля_проц
FROM mv_repair_cost_def
GROUP BY category_name
ORDER BY затраты DESC;

-- Место ТС по затратам на ремонт
CREATE VIEW lr6_report_07 AS
SELECT vc.transport_kind AS вид, m.registration_number AS гос_номер,
       m.model_name AS модель, m.total_cost AS затраты,
       RANK() OVER (PARTITION BY vc.transport_kind ORDER BY m.total_cost DESC) AS место
FROM mv_repair_cost_def m
JOIN vehicle_category vc ON vc.category_name = m.category_name
ORDER BY вид, место;

-- ТС с затратами на ремонт выше средних
CREATE VIEW lr6_report_08 AS
SELECT registration_number AS гос_номер, model_name AS модель,
       category_name AS категория, total_cost AS затраты,
       (SELECT CAST(ROUND(AVG(total_cost)) AS INTEGER) FROM mv_repair_cost_def) AS среднее
FROM mv_repair_cost_def
WHERE total_cost > (SELECT AVG(total_cost) FROM mv_repair_cost_def)
ORDER BY total_cost DESC;

-- Пробег и интенсивность эксплуатации
CREATE VIEW lr6_report_09 AS
SELECT vc.transport_kind AS вид, strftime('%Y-%m', u.record_date) AS месяц,
       COUNT(DISTINCT u.vehicle_id) AS ТС, SUM(u.period_mileage) AS пробег_км,
       ROUND(AVG(u.usage_intensity), 1) AS интенсивность_проц
FROM vehicle_usage u
JOIN vehicle v           ON v.vehicle_id = u.vehicle_id
JOIN vehicle_category vc ON vc.vehicle_category_id = v.vehicle_category_id
GROUP BY вид, месяц
ORDER BY вид, месяц;

-- Работа ремонтных бригад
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

-- Замена и ремонт узлов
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

-- Грузоперевозки по типам груза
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

-- Численность по подразделениям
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

-- Водители и закреплённые автомобили
CREATE VIEW lr6_report_14 AS
SELECT e.full_name AS Водитель, v.registration_number AS Госномер,
       a.start_date AS Закреплён_с, a.end_date AS Закреплён_по
FROM driver_vehicle_assignment a JOIN driver d USING (driver_id)
JOIN employee e USING (employee_id) JOIN vehicle v USING (vehicle_id)
ORDER BY e.full_name, a.start_date;

-- Поступление и списание транспорта
CREATE VIEW lr6_report_15 AS
SELECT v.registration_number AS Госномер, m.model_name AS Модель,
       v.received_date AS Поступление, v.writeoff_date AS Списание
FROM vehicle v JOIN vehicle_model m USING (model_id)
ORDER BY v.received_date, v.registration_number;

COMMIT;
