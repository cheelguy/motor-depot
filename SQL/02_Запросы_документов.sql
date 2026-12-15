-- Запросы документов. Выполнять на поставляемой учебной базе после создания представлений.

-- Исправные автобусы и их маршруты
SELECT * FROM lr6_report_01;

-- Исправные автобусы без водителя
SELECT * FROM lr6_report_02;

-- Пассажирский транспорт по гаражам
SELECT * FROM lr6_report_03;

-- Загрузка маршрутов за октябрь 2026
SELECT * FROM lr6_report_04;

-- Затраты на ремонт по категориям ТС
SELECT * FROM lr6_report_06;

-- Место ТС по затратам на ремонт
SELECT * FROM lr6_report_07;

-- ТС с затратами на ремонт выше средних
SELECT * FROM lr6_report_08;

-- Пробег и интенсивность эксплуатации
SELECT * FROM lr6_report_09;

-- Работа ремонтных бригад
SELECT * FROM lr6_report_10;

-- Замена и ремонт узлов
SELECT * FROM lr6_report_11;

-- Грузоперевозки по типам груза
SELECT * FROM lr6_report_12;

-- Численность по подразделениям
SELECT * FROM lr6_report_13;

-- Водители и закреплённые автомобили
SELECT * FROM lr6_report_14;

-- Поступление и списание транспорта
SELECT * FROM lr6_report_15;

-- Состав бригад и подчинённость
SELECT * FROM lr6_report_16;

-- Работы по специалистам
SELECT * FROM lr6_report_17;

-- Операции с узлами по ТС и гаражам
SELECT * FROM lr6_report_18;

-- Запросы по заданию (пункты 1–12 списка запросов варианта) параметризованы.
-- Их текст и параметры хранятся в таблицах report_query и report_parameter
-- (скрипт 03_Запросы_по_заданию.sql). Просмотр текста запросов:
SELECT m.item_name, q.query_text
FROM report_query q JOIN menu m USING (menu_id)
WHERE m.parent_id = 340
ORDER BY m.display_order;

-- Параметры запросов: имя в тексте запроса — $name.
SELECT m.item_name, p.position, p.name, p.caption, p.kind, p.default_value, p.required
FROM report_parameter p JOIN menu m USING (menu_id)
ORDER BY m.menu_id, p.position;
