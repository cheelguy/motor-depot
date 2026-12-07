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

    public DataSnapshot ReadReport()
    {
        using var db = database.Connect();
        using var transaction = db.BeginTransaction(deferred: true);
        var entry = Verify(db, transaction).Entry;
        return Read(db, transaction, ReportQuery(entry));
    }

    public void AssertReadable()
    {
        using var connection = database.Connect();
        Verify(connection, null);
    }

    public string ReportQuery() => ReportQuery(Entry);

    private static string ReportQuery(MenuEntry entry)
    {
        if (entry.Library != "MotorDepot.Documents.dll" || entry.Function != "ShowReport" ||
            entry.Source is null || !Regex.IsMatch(entry.Source, @"\Alr6_report_[0-9]{2}\z"))
            throw new InvalidOperationException("Для этого пункта не задан запрос документа.");
        return $"SELECT * FROM {Identifier(entry.Source)}";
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
                return date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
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
