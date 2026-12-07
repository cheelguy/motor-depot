-- Применяется к рабочей копии базы лабораторной 6. Номера 316–318 зарезервированы для ЛР7–8.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;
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
INSERT INTO menu(menu_id, parent_id, item_name, dll_name, function_name, display_order, source_name) VALUES
  (316, 300, 'Состав бригад и подчинённость', 'MotorDepot.Documents.dll', 'ShowReport', 15, 'lr6_report_16'),
  (317, 300, 'Работы по специалистам', 'MotorDepot.Documents.dll', 'ShowReport', 16, 'lr6_report_17'),
  (318, 300, 'Операции с узлами по ТС и гаражам', 'MotorDepot.Documents.dll', 'ShowReport', 17, 'lr6_report_18');
-- Документы получают только роли, уже допущенные к связанным сведениям по ЛР6.
INSERT INTO user_right(user_id, menu_id, r, w, e, d)
SELECT user_id, 316, 1, 0, 0, 0 FROM v_user_menu JOIN app_user USING (login) WHERE menu_id = 313
UNION ALL
SELECT user_id, 317, 1, 0, 0, 0 FROM v_user_menu JOIN app_user USING (login) WHERE menu_id IN (42, 310) GROUP BY user_id
UNION ALL
SELECT user_id, 318, 1, 0, 0, 0 FROM v_user_menu JOIN app_user USING (login) WHERE menu_id = 311;
COMMIT;
