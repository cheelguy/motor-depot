# Автопредприятие

## Команды

Windows x64, SDK .NET 10. Команды из папки решения.

- Собрать проект: `dotnet build MotorDepot.sln -c Release`
- Запустить приложение: `dotnet run --project MotorDepot.Host`
- Открыть учебную базу из комплекта: `dotnet run --project MotorDepot.Host -- --db "Данные/lab6.db"`
- Собрать автономную версию: `dotnet publish MotorDepot.Host -c Release -r win-x64 --self-contained -o publish`
- Проверить приложение на копии базы: `dotnet run --project Проверка -- "Данные/lab6.db"`
- Добавить администратора в существующую рабочую базу (PowerShell, нужен sqlite3): `sqlite3 "$env:LOCALAPPDATA\MotorDepot\lab6.db" ".read Данные/Добавление_администратора.sql"`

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
