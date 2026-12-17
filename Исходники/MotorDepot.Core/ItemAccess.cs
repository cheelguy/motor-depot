using System.Globalization;
using System.Text.RegularExpressions;

using Microsoft.Data.Sqlite;

namespace MotorDepot;

public sealed class ItemAccess
{
    private readonly Database database;
    private readonly long userId;
    private readonly GrantedItem item;

    internal ItemAccess(Database database, long userId, GrantedItem item)
    {
        this.database = database;
        this.userId = userId;
        this.item = item;
    }

    public MenuEntry Entry => item.Entry;
    public string Title => Entry.Title;
    public Rights Rights => item.Rights;

    public TableData ReadTable()
    {
        using var db = database.Connect();
        using var transaction = db.BeginTransaction(deferred: true);
        var access = Verify(db, transaction);
        var table = Catalog.Table(access.Entry);
        var columns = Columns(db, transaction, table);
        var key = columns.Single(column => column.PrimaryKey);
        var snapshot = Read(db, transaction, $"SELECT * FROM {table} ORDER BY {Identifier(key.Name)}", columns);
        return new(snapshot, Catalog.Lookups(db, transaction, table));
    }

    /// <summary>
    /// Выполняет запрос выходного документа с параметрами пользователя.
    /// Значения, не переданные явно, берутся из описания параметров по умолчанию.
    /// </summary>
    public DataSnapshot ReadReport(IReadOnlyDictionary<string, string?>? values = null)
    {
        // Документы читаются через соединение только для чтения: запрос не может изменить данные.
        using var db = database.Connect(readOnly: true);
        using var transaction = db.BeginTransaction(deferred: true);
        var entry = Verify(db, transaction).Entry;
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = ReportText(db, transaction, entry);
        var parameters = LoadParameters(db, transaction, entry.Id);
        var bound = new Dictionary<string, object>();
        foreach (var parameter in parameters)
        {
            var raw = values is not null && values.TryGetValue(parameter.Name, out var given) ? given : parameter.DefaultValue;
            bound[parameter.Name] = ParameterValue(parameter, raw);
            command.Parameters.AddWithValue("$" + parameter.Name, bound[parameter.Name]);
        }
        if (bound.TryGetValue("date_from", out var from) && bound.TryGetValue("date_to", out var to) &&
            from is string start && to is string end && string.CompareOrdinal(start, end) > 0)
            throw new ArgumentException("Начало периода позже его окончания.");
        return Read(command);
    }

    /// <summary>Возвращает описание параметров документа и списки допустимых значений.</summary>
    public IReadOnlyList<ReportParameter> ReportParameters()
    {
        using var db = database.Connect(readOnly: true);
        using var transaction = db.BeginTransaction(deferred: true);
        var entry = Verify(db, transaction).Entry;
        ReportText(db, transaction, entry);
        return LoadParameters(db, transaction, entry.Id);
    }

    public void AssertReadable()
    {
        using var connection = database.Connect();
        Verify(connection, null);
    }

    public string ReportQuery()
    {
        using var db = database.Connect(readOnly: true);
        using var transaction = db.BeginTransaction(deferred: true);
        return ReportText(db, transaction, Verify(db, transaction).Entry);
    }

    private static string ReportText(SqliteConnection db, SqliteTransaction transaction, MenuEntry entry)
    {
        if (entry.Library != "MotorDepot.Documents.dll" || entry.Function != "ShowReport")
            throw new InvalidOperationException("Для этого пункта не задан запрос документа.");
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = "SELECT query_text FROM report_query WHERE menu_id = $menu";
        command.Parameters.AddWithValue("$menu", entry.Id);
        return command.ExecuteScalar() as string
            ?? throw new InvalidOperationException("Для этого пункта не задан запрос документа.");
    }

    private static List<ReportParameter> LoadParameters(SqliteConnection db, SqliteTransaction transaction, long menuId)
    {
        var raw = new List<(string Name, string Caption, string Kind, string? Source, string? Default, bool Required)>();
        using (var command = db.CreateCommand())
        {
            command.Transaction = transaction;
            command.CommandText = """
                SELECT name, caption, kind, source, default_value, required
                FROM report_parameter WHERE menu_id = $menu ORDER BY position
                """;
            command.Parameters.AddWithValue("$menu", menuId);
            using var rows = command.ExecuteReader();
            while (rows.Read())
                raw.Add((rows.GetString(0), rows.GetString(1), rows.GetString(2),
                    rows.IsDBNull(3) ? null : rows.GetString(3), rows.IsDBNull(4) ? null : rows.GetString(4),
                    rows.GetBoolean(5)));
        }

        var result = new List<ReportParameter>();
        foreach (var (name, caption, kind, source, value, required) in raw)
        {
            var options = Options(db, transaction, kind, source);
            var initial = kind == "date" && value == "today"
                ? DateTime.Today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
                : value;
            // Для обязательного списка без значения по умолчанию выбирается первый элемент.
            if (initial is null && required && kind != "date")
                initial = options.FirstOrDefault()?.Value;
            result.Add(new(name, caption, kind, required, initial, options));
        }
        return result;
    }

    private static IReadOnlyList<ParameterOption> Options(SqliteConnection db, SqliteTransaction transaction,
        string kind, string? source)
    {
        if (kind == "choice")
        {
            return (source ?? "").Split('|', StringSplitOptions.RemoveEmptyEntries)
                .Select(part => part.Split('=', 2))
                .Select(pair => new ParameterOption(pair[0], pair[^1]))
                .ToArray();
        }
        if (kind != "lookup")
            return [];

        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = source ?? throw new InvalidOperationException("Для списка параметра не задан запрос.");
        using var rows = command.ExecuteReader();
        var result = new List<ParameterOption>();
        while (rows.Read())
            result.Add(new(Convert.ToString(rows.GetValue(0), CultureInfo.InvariantCulture),
                rows.IsDBNull(1) ? "" : rows.GetString(1)));
        return result;
    }

    private static object ParameterValue(ReportParameter parameter, string? raw)
    {
        raw = raw?.Trim();
        if (string.IsNullOrEmpty(raw))
        {
            if (parameter.Required)
                throw new ArgumentException($"Укажите параметр «{parameter.Caption}».");
            return DBNull.Value;
        }
        switch (parameter.Kind)
        {
            case "date":
                if (DateOnly.TryParseExact(raw, ["yyyy-MM-dd", "dd.MM.yyyy"], CultureInfo.InvariantCulture,
                        DateTimeStyles.None, out var date))
                    return date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                throw new ArgumentException($"Проверьте дату «{parameter.Caption}». Формат: ДД.ММ.ГГГГ.");
            case "lookup":
            case "choice":
                if (!parameter.Options.Any(option => option.Value == raw))
                    throw new ArgumentException($"Выберите значение параметра «{parameter.Caption}» из списка.");
                return parameter.Kind == "lookup" &&
                       long.TryParse(raw, NumberStyles.Integer, CultureInfo.InvariantCulture, out var id)
                    ? id
                    : raw;
            default:
                throw new InvalidOperationException("Неизвестный вид параметра документа.");
        }
    }

    public void SaveRow(long? key, IReadOnlyDictionary<string, string?> fields, object?[]? original = null)
    {
        using var db = database.Connect();
        using var transaction = db.BeginTransaction();
        var access = Verify(db, transaction);
        if (key.HasValue ? !access.Rights.Edit : !access.Rights.Write)
            throw new UnauthorizedAccessException(key.HasValue ? "Редактирование запрещено." : "Добавление запрещено.");

        var table = Catalog.Table(access.Entry);
        var columns = Columns(db, transaction, table);
        var keyColumn = columns.Single(column => column.PrimaryKey);
        var names = new List<string>();
        var parameters = new List<string>();
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        foreach (var column in columns.Where(column => !column.PrimaryKey))
        {
            if (!fields.TryGetValue(column.Name, out var raw))
                continue;
            if (!key.HasValue && string.IsNullOrEmpty(raw) && column.DefaultValue is not null)
                continue;
            var parameter = $"$p{parameters.Count}";
            command.Parameters.AddWithValue(parameter, FieldValue(column, raw));
            names.Add(Identifier(column.Name));
            parameters.Add(parameter);
        }

        if (key.HasValue)
        {
            if (names.Count == 0)
                throw new ArgumentException("Укажите поля для изменения.");
            var setters = names.Zip(parameters, (name, parameter) => $"{name} = {parameter}");
            command.CommandText = $"UPDATE {table} SET {string.Join(", ", setters)} WHERE {Identifier(keyColumn.Name)} = $key";
            command.Parameters.AddWithValue("$key", key.Value);
        }
        else
        {
            command.CommandText = names.Count == 0
                ? $"INSERT INTO {table} DEFAULT VALUES"
                : $"INSERT INTO {table} ({string.Join(", ", names)}) VALUES ({string.Join(", ", parameters)})";
        }

        if (key.HasValue && original is not null)
            AddOriginalCondition(command, columns, original);
        CheckChange(command);
        transaction.Commit();
    }

    public void DeleteRow(long key, object?[]? original = null)
    {
        using var db = database.Connect();
        using var transaction = db.BeginTransaction();
        var access = Verify(db, transaction);
        if (!access.Rights.Delete)
            throw new UnauthorizedAccessException("Удаление запрещено.");
        var table = Catalog.Table(access.Entry);
        var columns = Columns(db, transaction, table);
        var keyColumn = columns.Single(column => column.PrimaryKey);
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = $"DELETE FROM {table} WHERE {Identifier(keyColumn.Name)} = $key";
        command.Parameters.AddWithValue("$key", key);
        if (original is not null)
            AddOriginalCondition(command, columns, original);
        CheckChange(command);
        transaction.Commit();
    }

    public void ChangePassword(string oldPassword, string newPassword) =>
        database.ChangePassword(userId, Entry.Id, oldPassword, newPassword);

    /// <summary>Пользователи программы для настройки прав.</summary>
    public IReadOnlyList<UserAccount> Users()
    {
        using var db = database.Connect(readOnly: true);
        using var transaction = db.BeginTransaction(deferred: true);
        RightsAdministration(db, transaction);
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = """
            SELECT u.user_id, u.login, e.full_name, u.is_active
            FROM app_user u JOIN employee e USING (employee_id)
            ORDER BY u.login
            """;
        using var rows = command.ExecuteReader();
        var result = new List<UserAccount>();
        while (rows.Read())
            result.Add(new(rows.GetInt64(0), rows.GetString(1), rows.GetString(2), rows.GetBoolean(3)));
        return result;
    }

    /// <summary>
    /// Права пользователя на все конечные пункты меню в порядке меню.
    /// Пункт без строки в user_right возвращается с пустыми правами.
    /// </summary>
    public IReadOnlyList<MenuRight> UserRights(long user)
    {
        using var db = database.Connect(readOnly: true);
        using var transaction = db.BeginTransaction(deferred: true);
        RightsAdministration(db, transaction);
        return ReadUserRights(db, transaction, user);
    }

    /// <summary>
    /// Сохраняет права пользователя. <paramref name="original"/> — права, которые видел администратор:
    /// если в базе они уже другие, сохранение отклоняется (оптимистическая блокировка).
    /// </summary>
    public void SaveUserRights(long user, IReadOnlyList<MenuRight> original, IReadOnlyList<MenuRight> changed)
    {
        using var db = database.Connect();
        using var transaction = db.BeginTransaction();
        if (!RightsAdministration(db, transaction).Rights.Edit)
            throw new UnauthorizedAccessException("Изменение прав запрещено.");

        var current = ReadUserRights(db, transaction, user);
        if (!current.SequenceEqual(original))
            throw new InvalidOperationException("Права пользователя изменились. Обновите список.");
        var known = current.ToDictionary(right => right.MenuId);
        foreach (var right in changed)
        {
            if (!known.ContainsKey(right.MenuId))
                throw new ArgumentException("Права выдаются только на команды меню.");
            var (r, w, e, d) = right.Rights;
            if (!r && (w || e || d))
                throw new ArgumentException($"Пункт «{right.Title}»: без чтения нельзя выдать добавление, изменение или удаление.");
        }
        // Администратор не может закрыть себе этот пункт: иначе права больше некому будет настроить.
        if (user == userId && changed.FirstOrDefault(right => right.MenuId == Entry.Id) is { } own &&
            !(own.Rights.Read && own.Rights.Edit))
            throw new InvalidOperationException("Нельзя снять у себя чтение и изменение пункта «Права пользователей».");

        using var command = db.CreateCommand();
        command.Transaction = transaction;
        foreach (var right in changed)
        {
            command.Parameters.Clear();
            command.Parameters.AddWithValue("$user", user);
            command.Parameters.AddWithValue("$menu", right.MenuId);
            var (r, w, e, d) = right.Rights;
            if (!r)
            {
                // Пустые права не хранятся: строка удаляется.
                command.CommandText = "DELETE FROM user_right WHERE user_id = $user AND menu_id = $menu";
            }
            else
            {
                command.CommandText = """
                    INSERT INTO user_right(user_id, menu_id, r, w, e, d) VALUES ($user, $menu, 1, $w, $e, $d)
                    ON CONFLICT (user_id, menu_id) DO UPDATE SET r = 1, w = excluded.w, e = excluded.e, d = excluded.d
                    """;
                command.Parameters.AddWithValue("$w", w ? 1 : 0);
                command.Parameters.AddWithValue("$e", e ? 1 : 0);
                command.Parameters.AddWithValue("$d", d ? 1 : 0);
            }
            command.ExecuteNonQuery();
        }
        transaction.Commit();
    }

    private GrantedItem RightsAdministration(SqliteConnection db, SqliteTransaction transaction)
    {
        var access = Verify(db, transaction);
        if (access.Entry.Library != "MotorDepot.Settings.dll" || access.Entry.Function != "ManageRights")
            throw new UnauthorizedAccessException("Настройка прав недоступна в этом пункте.");
        return access;
    }

    private static List<MenuRight> ReadUserRights(SqliteConnection db, SqliteTransaction transaction, long user)
    {
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = "SELECT count(*) FROM app_user WHERE user_id = $user";
        command.Parameters.AddWithValue("$user", user);
        if (Convert.ToInt64(command.ExecuteScalar()) == 0)
            throw new ArgumentException("Пользователь не найден.");

        // Путь раздела и порядок строк строятся рекурсивно по дереву меню.
        command.CommandText = """
            WITH RECURSIVE tree(menu_id, path, sort) AS (
              SELECT menu_id, item_name, printf('%04d', display_order) FROM menu WHERE parent_id = 0
              UNION ALL
              SELECT m.menu_id, t.path || ' / ' || m.item_name, t.sort || '.' || printf('%04d', m.display_order)
              FROM menu m JOIN tree t ON m.parent_id = t.menu_id
            )
            SELECT m.menu_id, p.path, m.item_name,
                   coalesce(r.r, 0), coalesce(r.w, 0), coalesce(r.e, 0), coalesce(r.d, 0)
            FROM menu m
            JOIN tree t ON t.menu_id = m.menu_id
            JOIN tree p ON p.menu_id = m.parent_id
            LEFT JOIN user_right r ON r.menu_id = m.menu_id AND r.user_id = $user
            WHERE m.dll_name IS NOT NULL
            ORDER BY t.sort
            """;
        using var rows = command.ExecuteReader();
        var result = new List<MenuRight>();
        while (rows.Read())
            result.Add(new(rows.GetInt64(0), rows.GetString(1), rows.GetString(2),
                new(rows.GetBoolean(3), rows.GetBoolean(4), rows.GetBoolean(5), rows.GetBoolean(6))));
        return result;
    }

    private static void AddOriginalCondition(SqliteCommand command, List<DataColumn> columns, object?[] original)
    {
        if (original.Length != columns.Count)
            throw new InvalidOperationException("Структура таблицы изменилась. Обновите данные.");
        for (var index = 0; index < columns.Count; index++)
        {
            var parameter = $"$old{index}";
            command.CommandText += $" AND {Identifier(columns[index].Name)} IS {parameter}";
            command.Parameters.AddWithValue(parameter, original[index] ?? DBNull.Value);
        }
    }

    private GrantedItem Verify(SqliteConnection db, SqliteTransaction? transaction)
    {
        var current = database.Access(db, transaction, userId, item.Entry.Id);
        if (current.Entry != item.Entry)
            throw new InvalidOperationException("Пункт меню изменился. Откройте его заново.");
        return current;
    }

    internal static string Identifier(string name)
    {
        if (!Regex.IsMatch(name, @"\A[a-z][a-z0-9_]*\z", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant))
            throw new InvalidOperationException("Недопустимое имя объекта SQLite.");
        return "\"" + name + "\"";
    }

    private static List<DataColumn> Columns(SqliteConnection db, SqliteTransaction transaction, string table)
    {
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = $"PRAGMA table_info({table})";
        using var rows = command.ExecuteReader();
        var result = new List<DataColumn>();
        while (rows.Read())
        {
            result.Add(new(rows.GetString(1), rows.GetString(2), rows.GetBoolean(3),
                rows.GetInt64(5) > 0, rows.IsDBNull(4) ? null : rows.GetString(4)));
        }
        return result;
    }

    private static DataSnapshot Read(SqliteConnection db, SqliteTransaction transaction, string sql,
        IReadOnlyList<DataColumn>? columns = null)
    {
        using var command = db.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = sql;
        return Read(command, columns);
    }

    private static DataSnapshot Read(SqliteCommand command, IReadOnlyList<DataColumn>? columns = null)
    {
        using var rows = command.ExecuteReader();
        columns ??= Enumerable.Range(0, rows.FieldCount).Select(i => new DataColumn(rows.GetName(i), "", false, false, null)).ToArray();
        var result = new List<object?[]>();
        while (rows.Read())
        {
            var row = new object?[rows.FieldCount];
            for (var i = 0; i < row.Length; i++)
                row[i] = rows.IsDBNull(i) ? null : rows.GetValue(i);
            result.Add(row);
        }
        return new(columns, result);
    }

    private static object FieldValue(DataColumn column, string? raw)
    {
        raw = raw?.Trim();
        if (string.IsNullOrEmpty(raw))
        {
            if (column.Required)
                throw new ArgumentException($"Заполните поле «{Catalog.Caption(column.Name)}».");
            return DBNull.Value;
        }
        if (Catalog.IsDate(column.Name))
        {
            if (DateOnly.TryParseExact(raw, ["yyyy-MM-dd", "dd.MM.yyyy"], CultureInfo.InvariantCulture,
                    DateTimeStyles.None, out var date))
            {
                // Данные из будущего не принимаются: дата события не может быть позже сегодняшнего дня.
                if (date > DateOnly.FromDateTime(DateTime.Today))
                    throw new ArgumentException($"«{Catalog.Caption(column.Name)}»: дата не может быть позже сегодняшнего дня.");
                if (date.Year < 1900)
                    throw new ArgumentException($"«{Catalog.Caption(column.Name)}»: укажите дату не раньше 01.01.1900.");
                return date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
            }
            throw new ArgumentException($"Проверьте дату «{Catalog.Caption(column.Name)}». Формат: ДД.ММ.ГГГГ.");
        }
        if (column.Type == "INTEGER")
        {
            if (long.TryParse(raw, NumberStyles.Integer, CultureInfo.InvariantCulture, out var integer))
                return integer;
            throw new ArgumentException($"В поле «{Catalog.Caption(column.Name)}» нужно целое число.");
        }
        if (column.Type is "NUMERIC" or "REAL")
        {
            if (double.TryParse(raw.Replace(',', '.'), NumberStyles.Float, CultureInfo.InvariantCulture, out var number) && double.IsFinite(number))
                return number;
            throw new ArgumentException($"В поле «{Catalog.Caption(column.Name)}» нужно число.");
        }
        return raw;
    }

    private static void CheckChange(SqliteCommand command)
    {
        if (command.ExecuteNonQuery() != 1)
            throw new InvalidOperationException("Запись была изменена или удалена. Обновите таблицу.");
    }
}
