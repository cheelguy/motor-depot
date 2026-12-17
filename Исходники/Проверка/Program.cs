using System.IO.Compression;
using System.Xml.Linq;
using Microsoft.Data.Sqlite;

namespace MotorDepot;

static class Program
{
    private static void Main(string[] args)
    {
        Verification.Run(args.Length == 1 ? args[0] : "Данные/lab6.db");
    }
}

static class Verification
{
    public static void Run(string source)
    {
        var path = Path.Combine(Path.GetTempPath(), $"lab6-check-{Guid.NewGuid():N}.db");
        try
        {
            var original = new Database(Path.GetFullPath(source));
            using (var from = original.Connect())
            using (var to = new SqliteConnection($"Data Source={path}"))
            {
                to.Open();
                from.BackupDatabase(to);
            }
            var copy = new Database(path);
            CheckRightsUpgrade(copy, Path.Combine(Path.GetDirectoryName(Path.GetFullPath(source))!,
                "..", "..", "SQL", "04_Права_пользователей.sql"));
            CheckValidationUpgrade(copy, Path.Combine(Path.GetDirectoryName(Path.GetFullPath(source))!,
                "..", "..", "SQL", "05_Проверки_данных.sql"));
            Check(copy);
        }
        finally
        {
            // Соединения возвращаются в пул и держат файл открытым: в Windows его нельзя удалить без очистки пула.
            SqliteConnection.ClearAllPools();
            File.Delete(path);
        }
    }

    private static void Check(Database database)
    {
        if (database.Authenticate("ivanov", "wrong-password") is not null)
            throw new InvalidOperationException("Ошибочный пароль принят.");
        Console.WriteLine("Неверный пароль → отказ во входе");

        var director = Login(database, "ivanov", "Dir#2026");
        var routes = Open(database, director, 31);
        routes.SaveRow(null, new Dictionary<string, string?> { ["route_number"] = "99", ["route_name"] = "Пробная запись" });
        var id = (long)routes.ReadTable().Data.Rows.Single(row => Equals(row[1], "99"))[0]!;
        routes.SaveRow(id, new Dictionary<string, string?> { ["route_name"] = "Проверка изменения" });
        var saved = routes.ReadTable().Data.Rows.Single(row => Equals(row[0], id));
        if (!Equals(saved[2], "Проверка изменения"))
            throw new InvalidOperationException("Не подтверждено изменение маршрута.");
        routes.SaveRow(id, new Dictionary<string, string?> { ["route_name"] = "Другое изменение" }, saved);
        Reject<InvalidOperationException>(() => routes.DeleteRow(id, saved));
        Reject<SqliteException>(() => routes.SaveRow(null, new Dictionary<string, string?> { ["route_number"] = "99" }));
        Reject<ArgumentException>(() => routes.SaveRow(null, new Dictionary<string, string?> { ["route_number"] = " " }));
        routes.DeleteRow(id);
        if (routes.ReadTable().Data.Rows.Any(row => Equals(row[0], id)))
            throw new InvalidOperationException("Строка маршрута осталась после удаления.");
        Denied(() => Open(database, director, 11).DeleteRow(1));
        Console.WriteLine("ivanov: маршруты — добавление, изменение, удаление выполнены; пустой номер, дубль и устаревшее удаление отклонены");

        CheckScenario(database, "petrova", "Hr#2026", 11, 10, "apartment", "15", 21,
            "сотрудники — изменение выполнено, подвижной состав — доступ запрещён");
        CheckScenario(database, "smirnov", "Pass#2026", 33, 1, "passengers_count", "301", 34,
            "пассажиропоток — изменение выполнено, грузоперевозки — доступ запрещён");
        CheckScenario(database, "kuznetsova", "Cargo#2026", 34, 2, "cargo_volume", "14", 33,
            "грузоперевозки — изменение выполнено, пассажиропоток — доступ запрещён");
        CheckScenario(database, "volkov", "Eng#2026", 21, 5, "color", "белый", 42,
            "подвижной состав — изменение выполнено, выполненные работы — доступ запрещён");
        CheckScenario(database, "sokolov", "Gar#2026", 42, 1, "hours_spent", "5", 31,
            "выполненные работы — изменение выполнено, маршруты — доступ запрещён");

        var hr = Login(database, "petrova", "Hr#2026");
        Denied(() => Open(database, hr, 11).DeleteRow(10));
        var engineering = Login(database, "volkov", "Eng#2026");
        Denied(() => Open(database, engineering, 21).SaveRow(null, new Dictionary<string, string?>()));
        Console.WriteLine("Проверены отдельные флаги W и D при доступе к форме");

        var accessible = database.Menu(director.Id).Where(entry => entry.Library is not null).ToArray();
        var documents = 0;
        var tables = 0;
        foreach (var entry in accessible)
        {
            if (entry.Library == "MotorDepot.Documents.dll")
            {
                var report = Open(database, director, entry.Id).ReadReport();
                CheckExport(report);
                documents++;
            }
            if (entry.Library is "MotorDepot.References.dll" or "MotorDepot.Operations.dll")
            {
                var table = Open(database, director, entry.Id).ReadTable();
                CheckLookups(table);
                tables++;
            }
        }

        CheckAssignmentQueries(database, director);
        CheckRightsAdministration(database, director);
        CheckDataValidation(database, director);

        var usage = Open(database, director, 203);
        Reject<ArgumentException>(() => usage.SaveRow(null,
            new Dictionary<string, string?> { ["vehicle_id"] = "1", ["record_date"] = "31.02.2026" }));
        Reject<SqliteException>(() => Open(database, director, 31).DeleteRow(1));
        Console.WriteLine("Отклонены некорректная дата и удаление используемого маршрута.");
        Console.WriteLine($"Открыты {tables} таблиц с подписями внешних ключей и {documents} документов. Проверены книги XLSX.");

        var passwordChange = Open(database, hr, 402);
        passwordChange.ChangePassword("Hr#2026", "Temporary-2026");
        if (database.Authenticate("petrova", "Hr#2026") is not null)
            throw new InvalidOperationException("Старый пароль принят.");
        Login(database, "petrova", "Temporary-2026");
        Console.WriteLine("Смена пароля подтверждена повторным входом");
        var libraries = accessible.Select(entry => entry.Library).Distinct().Count();
        var reports = accessible.Count(entry => entry.Library == "MotorDepot.Documents.dll");
        Console.WriteLine($"Меню директора: {accessible.Length} команд, {libraries} DLL, {reports} документов открываются из SQLite");
    }

    private static void CheckAssignmentQueries(Database database, Session director)
    {
        // Все 12 запросов по заданию выполняются с параметрами по умолчанию и возвращают строки.
        var queries = database.Menu(director.Id).Where(entry => entry.ParentId == 340).ToArray();
        if (queries.Length != 12)
            throw new InvalidOperationException("В подменю «Запросы по заданию» должно быть 12 запросов.");
        foreach (var entry in queries)
        {
            var report = Open(database, director, entry.Id);
            if (report.ReadReport().Rows.Count == 0)
                throw new InvalidOperationException($"Запрос «{entry.Title}» не вернул строк.");
        }

        // Отбор по автомашине сужает перечень водителей.
        var drivers = Open(database, director, 341);
        var all = drivers.ReadReport().Rows.Count;
        var byVehicle = drivers.ReadReport(new Dictionary<string, string?> { ["vehicle_id"] = "13" }).Rows;
        if (byVehicle.Count == 0 || byVehicle.Count >= all ||
            byVehicle.Any(row => !Convert.ToString(row[3])!.Contains("Е345КМ154")))
            throw new InvalidOperationException("Отбор водителей по автомашине не выполнен.");

        // Пробег за день, месяц и год по одной машине согласован: день не больше месяца, месяц не больше года.
        var mileage = Open(database, director, 344);
        double Total(string grain) => mileage.ReadReport(new Dictionary<string, string?>
            { ["grain"] = grain, ["on_date"] = "2026-10-31", ["vehicle_id"] = "1" }).Rows
            .Sum(row => Convert.ToDouble(row[3]));
        if (!(Total("day") <= Total("month") && Total("month") <= Total("year")) || Total("year") <= 0)
            throw new InvalidOperationException("Пробег за день, месяц и год не согласован.");

        var repairs = Open(database, director, 345);
        Reject<ArgumentException>(() => repairs.ReadReport(new Dictionary<string, string?> { ["date_from"] = "31.02.2026" }));
        Reject<ArgumentException>(() => repairs.ReadReport(new Dictionary<string, string?>
            { ["date_from"] = "2026-12-31", ["date_to"] = "2026-01-01" }));
        Reject<ArgumentException>(() => repairs.ReadReport(new Dictionary<string, string?> { ["make_id"] = "999999" }));
        Reject<ArgumentException>(() => Open(database, director, 348).ReadReport(
            new Dictionary<string, string?> { ["vehicle_id"] = null }));

        // Диспетчеру грузового транспорта недоступен запрос о работах специалистов.
        var cargo = Login(database, "kuznetsova", "Cargo#2026");
        Denied(() => Open(database, cargo, 352));
        Console.WriteLine("Запросы по заданию: 12 запросов выполнены, проверены отбор, период, ошибочные параметры и права");
    }

    private static void CheckRightsUpgrade(Database database, string script)
    {
        // База прежней версии без пункта 403 дополняется сценарием при запуске программы.
        using (var connection = database.Connect())
        using (var command = connection.CreateCommand())
        {
            command.CommandText = "DELETE FROM user_right WHERE menu_id = 403; DELETE FROM menu WHERE menu_id = 403;";
            command.ExecuteNonQuery();
        }
        const string presence = "SELECT count(*) FROM menu WHERE menu_id = 403";
        database.Upgrade(script, presence);
        database.Upgrade(script, presence);
        var admin = Login(database, "admin", "Admin#2026");
        if (!database.Menu(admin.Id).Any(entry => entry.Id == 403))
            throw new InvalidOperationException("После обновления базы у администратора нет пункта «Права пользователей».");
        Console.WriteLine("Обновление базы: пункт «Права пользователей» добавлен администратору, повторный запуск ничего не меняет");
    }

    private static void CheckValidationUpgrade(Database database, string script)
    {
        // База прежней версии без триггеров проверки дополняется сценарием 05 при запуске программы.
        using (var connection = database.Connect())
        using (var command = connection.CreateCommand())
        {
            command.CommandText = "SELECT name FROM sqlite_master WHERE type = 'trigger' AND name LIKE 'trg_%_valid_%'";
            var names = new List<string>();
            using (var reader = command.ExecuteReader())
                while (reader.Read())
                    names.Add(reader.GetString(0));
            foreach (var name in names)
            {
                command.CommandText = $"DROP TRIGGER \"{name}\"";
                command.ExecuteNonQuery();
            }
        }
        const string presence = "SELECT count(*) FROM sqlite_master WHERE type = 'trigger' AND name = 'trg_employee_valid_bi'";
        database.Upgrade(script, presence);
        database.Upgrade(script, presence);
        using (var connection = database.Connect())
        using (var command = connection.CreateCommand())
        {
            command.CommandText = "SELECT count(*) FROM sqlite_master WHERE type = 'trigger' AND name LIKE 'trg_%_valid_%'";
            var count = Convert.ToInt64(command.ExecuteScalar());
            if (count != 72)
                throw new InvalidOperationException($"После обновления базы найдено {count} триггеров проверки вместо 72.");
            // Все строки учебной базы должны проходить новые проверки: повторная запись строки запускает триггер UPDATE.
            command.CommandText = "SELECT DISTINCT tbl_name FROM sqlite_master WHERE type = 'trigger' AND name LIKE 'trg_%_valid_bu'";
            var tables = new List<string>();
            using (var reader = command.ExecuteReader())
                while (reader.Read())
                    tables.Add(reader.GetString(0));
            using var transaction = connection.BeginTransaction();
            command.Transaction = transaction;
            foreach (var table in tables)
            {
                command.CommandText = $"UPDATE \"{table}\" SET rowid = rowid";
                command.ExecuteNonQuery();
            }
            // Без Commit транзакция откатывается при выходе из блока: учебная база не меняется.
            Console.WriteLine($"Обновление базы: добавлено 72 триггера проверки данных, все строки {tables.Count} таблиц им соответствуют");
        }
    }

    private static void CheckDataValidation(Database database, Session director)
    {
        var tomorrow = DateTime.Today.AddDays(1).ToString("dd.MM.yyyy", System.Globalization.CultureInfo.InvariantCulture);
        var hr = Login(database, "petrova", "Hr#2026");
        var employees = Open(database, hr, 11);
        void Wrong(ItemAccess form, long? key, string field, string value, string expected)
        {
            try
            {
                form.SaveRow(key, new Dictionary<string, string?> { [field] = value });
            }
            catch (Exception error) when (error is SqliteException or ArgumentException)
            {
                if (!error.Message.Contains(expected, StringComparison.Ordinal))
                    throw new InvalidOperationException($"Для «{value}» получено сообщение: {error.Message}");
                return;
            }
            throw new InvalidOperationException($"Значение «{value}» в поле {field} принято.");
        }

        // Программа отклоняет дату из будущего до обращения к базе, база — те же правила при любом способе записи.
        Wrong(employees, 10, "birth_date", tomorrow, "позже сегодняшнего дня");
        Wrong(employees, 10, "full_name", "Иванов1 Иван", "только русские буквы");
        Wrong(employees, 10, "full_name", "John Smith", "только русские буквы");
        Wrong(employees, 10, "house", "!!!", "Дом");
        Wrong(employees, 10, "apartment", "-5", "Квартира");
        Wrong(employees, 10, "birth_date", "01.01.2020", "не меньше 16 лет");
        employees.SaveRow(10, new Dictionary<string, string?> { ["full_name"] = "Салтыков-Щедрин Михаил Евграфович" });

        var smirnov = Login(database, "smirnov", "Pass#2026");
        Wrong(Open(database, smirnov, 33), 1, "record_date", tomorrow, "позже сегодняшнего дня");
        Wrong(Open(database, smirnov, 33), 1, "passengers_count", "1000000", "Число пассажиров");
        var routes = Open(database, director, 31);
        Wrong(routes, 1, "route_number", "##", "Номер маршрута");
        var vehicles = Open(database, director, 21);
        Wrong(vehicles, 1, "color", "123", "Цвет");
        Wrong(vehicles, 1, "body_number", "XTY52926OK0012345", "VIN");
        Wrong(vehicles, 1, "received_date", "01.01.1800", "не раньше 01.01.1900");
        var repairs = Open(database, Login(database, "volkov", "Eng#2026"), 41);
        Wrong(repairs, 1, "repair_cost", "1000000000000", "Стоимость ремонта");

        using (var connection = database.Connect())
        using (var command = connection.CreateCommand())
        {
            // Прямая запись в базу в обход программы тоже отклоняется.
            command.CommandText = "UPDATE cargo_transport SET transport_date = date('now', 'localtime', '+1 day') WHERE rowid = 1";
            Reject<SqliteException>(() => command.ExecuteNonQuery());
            command.CommandText = "UPDATE passenger_flow SET record_date = 'вчера' WHERE rowid = 1";
            Reject<SqliteException>(() => command.ExecuteNonQuery());
        }
        Console.WriteLine("Проверка данных: отклонены даты из будущего, ФИО с цифрами и латиницей, неверные дом, квартира, " +
                          "номер маршрута, цвет, VIN и выход за пределы чисел; двойная фамилия через дефис принята");
    }

    private static void CheckRightsAdministration(Database database, Session director)
    {
        // Пункт настройки прав есть только у администратора.
        if (database.Menu(director.Id).Any(entry => entry.Id == 403))
            throw new InvalidOperationException("Пункт «Права пользователей» виден директору.");
        Denied(() => Open(database, director, 403));

        var admin = Login(database, "admin", "Admin#2026");
        var rights = Open(database, admin, 403);
        Denied(() => Open(database, admin, 401).UserRights(admin.Id));
        var smirnov = rights.Users().Single(user => user.Login == "smirnov");
        var before = rights.UserRights(smirnov.Id);
        if (before.Count != database.Menu(admin.Id).Count(entry => entry.Library is not null) ||
            before.Any(right => !right.Rights.Read && (right.Rights.Write || right.Rights.Edit || right.Rights.Delete)))
            throw new InvalidOperationException("Список прав пользователя не совпадает с командами меню.");
        var cargo = before.Single(right => right.MenuId == 34);
        if (cargo.Rights.Read)
            throw new InvalidOperationException("У диспетчера пассажирского транспорта уже есть доступ к грузоперевозкам.");

        // Выдать чтение и изменение грузоперевозок, проверить вход, затем вернуть как было.
        rights.SaveUserRights(smirnov.Id, before, [cargo with { Rights = new(true, false, true, false) }]);
        var session = Login(database, "smirnov", "Pass#2026");
        if (!database.Menu(session.Id).Any(entry => entry.Id == 34))
            throw new InvalidOperationException("Выданное право не появилось в меню пользователя.");
        var opened = Open(database, session, 34);
        if (!opened.Rights.Edit || opened.Rights.Write || opened.Rights.Delete)
            throw new InvalidOperationException("Выданные флаги прав не совпали.");
        Reject<InvalidOperationException>(() => rights.SaveUserRights(smirnov.Id, before, [cargo]));
        var granted = rights.UserRights(smirnov.Id);
        rights.SaveUserRights(smirnov.Id, granted, [cargo]);
        if (!rights.UserRights(smirnov.Id).SequenceEqual(before))
            throw new InvalidOperationException("Права не вернулись к исходным.");
        Denied(() => Open(database, session, 34));

        // Ошибочные изменения отклоняются.
        Reject<ArgumentException>(() => rights.SaveUserRights(smirnov.Id, before,
            [cargo with { Rights = new(false, true, false, false) }]));
        var own = rights.UserRights(admin.Id);
        Reject<InvalidOperationException>(() => rights.SaveUserRights(admin.Id, own,
            [own.Single(right => right.MenuId == 403) with { Rights = new(true, false, false, false) }]));
        var engineer = Login(database, "volkov", "Eng#2026");
        Denied(() => Open(database, engineer, 403));
        Console.WriteLine("Права пользователей: администратор выдал и снял доступ smirnov к грузоперевозкам; " +
                          "устаревшие данные, права без чтения и закрытие пункта самому себе отклонены");
    }

    private static Session Login(Database database, string login, string password) =>
        database.Authenticate(login, password) ?? throw new InvalidOperationException($"Вход {login} не выполнен.");

    private static ItemAccess Open(Database database, Session session, long menuId)
    {
        return database.OpenItem(session, menuId);
    }

    private static void CheckScenario(Database database, string login, string password, long allowed, long key,
        string field, string value, long forbidden, string description)
    {
        var session = Login(database, login, password);
        var form = Open(database, session, allowed);
        form.SaveRow(key, new Dictionary<string, string?> { [field] = value });
        var data = form.ReadTable().Data;
        var index = data.Columns.ToList().FindIndex(column => column.Name == field);
        if (data.Rows.Single(row => Equals(row[0], key))[index]?.ToString() != value)
            throw new InvalidOperationException($"Изменение записи пользователя {login} не подтвердилось.");

        if (database.Menu(session.Id).Any(entry => entry.Id == forbidden))
            throw new InvalidOperationException($"Закрытый пункт есть в меню пользователя {login}.");
        Denied(() => Open(database, session, forbidden));
        Console.WriteLine($"{login}: {description}");
    }

    private static void CheckLookups(TableData table)
    {
        foreach (var (field, lookup) in table.Lookups)
        {
            var index = table.Data.Columns.ToList().FindIndex(column => column.Name == field);
            var labels = lookup.ToDictionary(option => option.Id!.Value, option => option.Text);
            foreach (var row in table.Data.Rows)
                if (row[index] is long key && (!labels.TryGetValue(key, out var label) || string.IsNullOrWhiteSpace(label)))
                    throw new InvalidOperationException($"У ссылки {field} нет подписи.");
        }
    }

    private static void CheckExport(DataSnapshot report)
    {
        using var output = new MemoryStream();
        Spreadsheet.Write(output, report);
        output.Position = 0;
        using var book = new ZipArchive(output, ZipArchiveMode.Read);
        using var contents = book.GetEntry("xl/worksheets/sheet1.xml")!.Open();
        XNamespace x = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";
        var sheet = XDocument.Load(contents).Descendants(x + "row").ToArray();
        if (sheet.Length != report.Rows.Count + 1 || sheet.Any(row => row.Elements(x + "c").Count() != report.Columns.Count))
            throw new InvalidOperationException("В книге не совпало количество строк или столбцов.");
    }

    private static void Denied(Action action) => Reject<UnauthorizedAccessException>(action);

    private static void Reject<TException>(Action action) where TException : Exception
    {
        try { action(); }
        catch (TException) { return; }
        throw new InvalidOperationException($"Ожидалось исключение {typeof(TException).Name}.");
    }
}
