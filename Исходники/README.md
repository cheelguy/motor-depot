# Автопредприятие

## Команды

Windows x64, SDK .NET 10. Команды из папки решения.

- Собрать проект: `dotnet build MotorDepot.sln -c Release`
- Запустить приложение: `dotnet run --project MotorDepot.Host`
- Открыть учебную базу из комплекта: `dotnet run --project MotorDepot.Host -- --db "Данные/lab6.db"`
- Собрать автономную версию: `dotnet publish MotorDepot.Host -c Release -r win-x64 --self-contained -o publish`
- Проверить приложение на копии базы: `dotnet run --project Проверка -- "Данные/lab6.db"`
- Добавить администратора в существующую рабочую базу (PowerShell, нужен sqlite3): `sqlite3 "$env:LOCALAPPDATA\MotorDepot\lab6.db" ".read Данные/Добавление_администратора.sql"`

## Обновление рабочей базы

Приложение при первом запуске копирует учебную базу в `%LOCALAPPDATA%\MotorDepot\lab6.db` и дальше работает с этой копией. Если копия создана прежней версией программы, при запуске в неё автоматически добавляются таблицы и запросы по заданию из `Seed/03_Запросы_по_заданию.sql`.

## Сборка для Windows

При каждом изменении исходников GitHub Actions (`.github/workflows/windows-build.yml`) выполняет консольную проверку, публикует автономную версию win-x64 и обновляет архив `Автопредприятие-Windows-x64.zip` в репозитории.

## Модули

Головной модуль `MotorDepot.exe` не ссылается на функциональные библиотеки при компиляции. Библиотеки `MotorDepot.References.dll`, `MotorDepot.Operations.dll`, `MotorDepot.Documents.dll`, `MotorDepot.Settings.dll` и `MotorDepot.Help.dll` копируются рядом с программой и загружаются во время работы по имени из таблицы `menu` (явное связывание).

Для удаления устаревшего столбца из рабочей базы закройте программу, сделайте резервную копию и выполните в PowerShell:

`sqlite3 -bail "$env:LOCALAPPDATA\MotorDepot\lab6.db" ".read Данные/Обновление_структуры_меню.sql"`

## Учебные учётные записи

- `admin`: `Admin#2026`
- `ivanov`: `Dir#2026`
- `petrova`: `Hr#2026`
- `smirnov`: `Pass#2026`
- `kuznetsova`: `Cargo#2026`
- `volkov`: `Eng#2026`
- `sokolov`: `Gar#2026`
