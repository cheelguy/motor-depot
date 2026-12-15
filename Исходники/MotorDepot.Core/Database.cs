using System.Security.Cryptography;
using Microsoft.Data.Sqlite;

namespace MotorDepot;

public record Session(long Id, string Login, string Employee)
{
    public string Role => Login switch
    {
        "admin" => "Администратор",
        "ivanov" => "Директор",
        "petrova" => "Менеджер по учёту кадров",
        "smirnov" => "Диспетчер пассажирского транспорта",
        "kuznetsova" => "Диспетчер грузового транспорта",
        "volkov" => "Инженер гаражного хозяйства",
        "sokolov" => "Начальник гаража",
        _ => "Сотрудник"
    };
}
public record MenuEntry(long Id, long? ParentId, string Title, string? Library, string? Function, string? Source);
public record GrantedItem(MenuEntry Entry, Rights Rights);

public sealed class Database(string path)
{
    /// <summary>
    /// Дополняет рабочую копию базы, созданную прежней версией программы,
    /// таблицами и запросами по заданию из сценария обновления.
    /// </summary>
    public void Upgrade(string scriptPath)
    {
        using var connection = Connect();
        using (var check = connection.CreateCommand())
        {
            check.CommandText = "SELECT count(*) FROM sqlite_master WHERE type = 'table' AND name = 'report_query'";
            if (Convert.ToInt64(check.ExecuteScalar()) > 0)
                return;
        }
        if (!File.Exists(scriptPath))
            throw new FileNotFoundException("Не найден сценарий обновления базы.", scriptPath);
        using var upgrade = connection.CreateCommand();
        upgrade.CommandText = File.ReadAllText(scriptPath);
        upgrade.ExecuteNonQuery();
    }

    public SqliteConnection Connect(bool readOnly = false)
    {
        var connection = new SqliteConnection(new SqliteConnectionStringBuilder
        {
            DataSource = path, Mode = readOnly ? SqliteOpenMode.ReadOnly : SqliteOpenMode.ReadWrite, ForeignKeys = true
        }.ToString());
        connection.Open();
        return connection;
    }

    public Session? Authenticate(string login, string password)
    {
        using var connection = Connect();
        using var query = connection.CreateCommand();
        query.CommandText = """
            SELECT u.user_id, u.login, e.full_name, u.password_hash, u.password_salt
            FROM app_user u JOIN employee e USING (employee_id)
            WHERE u.login = $login AND u.is_active = 1
            """;
        query.Parameters.AddWithValue("$login", login.Trim());
        using var row = query.ExecuteReader();
        if (!row.Read() || !PasswordMatches(password, row.GetString(3), row.GetString(4)))
            return null;
        return new(row.GetInt64(0), row.GetString(1), row.GetString(2));
    }

    public void ChangePassword(long userId, long menuId, string oldPassword, string newPassword)
    {
        if (newPassword.Length < 8)
            throw new ArgumentException("Введите новый пароль длиной от 8 символов.");
        using var connection = Connect();
        using var transaction = connection.BeginTransaction();
        var access = Access(connection, transaction, userId, menuId);
        if (access.Entry.Function != "ChangePassword" || access.Entry.Library != "MotorDepot.Settings.dll")
            throw new UnauthorizedAccessException("Смена пароля недоступна в этом пункте.");
        using var query = connection.CreateCommand();
        query.Transaction = transaction;
        query.CommandText = "SELECT password_hash, password_salt FROM app_user WHERE user_id = $id AND is_active = 1";
        query.Parameters.AddWithValue("$id", userId);
        using (var row = query.ExecuteReader())
        {
            if (!row.Read() || !PasswordMatches(oldPassword, row.GetString(0), row.GetString(1)))
                throw new InvalidOperationException("Неверный текущий пароль.");
        }

        var salt = RandomNumberGenerator.GetBytes(16);
        query.CommandText = "UPDATE app_user SET password_hash = $hash, password_salt = $salt WHERE user_id = $id";
        query.Parameters.AddWithValue("$hash", Convert.ToHexString(HashPassword(newPassword, salt)).ToLowerInvariant());
        query.Parameters.AddWithValue("$salt", Convert.ToHexString(salt).ToLowerInvariant());
        query.ExecuteNonQuery();
        transaction.Commit();
    }

    public IEnumerable<MenuEntry> Menu(long userId)
    {
        using var connection = Connect();
        using var query = connection.CreateCommand();
        query.CommandText = """
            SELECT v.menu_id, v.parent_id, v.item_name, v.dll_name, v.function_name
            FROM v_user_menu v JOIN app_user u ON u.login = v.login
            WHERE u.user_id = $user
            ORDER BY v.parent_id, v.display_order
            """;
        query.Parameters.AddWithValue("$user", userId);
        using var rows = query.ExecuteReader();
        while (rows.Read())
            yield return ReadMenu(rows);
    }

    public ItemAccess OpenItem(Session session, long menuId)
    {
        using var connection = Connect();
        return new(this, session.Id, Access(connection, null, session.Id, menuId));
    }

    internal GrantedItem Access(SqliteConnection connection, SqliteTransaction? transaction, long userId, long menuId)
    {
        using var query = connection.CreateCommand();
        query.Transaction = transaction;
        query.CommandText = """
            SELECT m.menu_id, m.parent_id, m.item_name, m.dll_name, m.function_name,
                   r.r, r.w, r.e, r.d
            FROM menu m JOIN user_right r USING (menu_id) JOIN app_user u USING (user_id)
            WHERE m.menu_id = $menu AND r.user_id = $user AND u.is_active = 1
              AND r.r = 1 AND m.dll_name IS NOT NULL
            """;
        query.Parameters.AddWithValue("$menu", menuId);
        query.Parameters.AddWithValue("$user", userId);
        using var row = query.ExecuteReader();
        if (!row.Read())
            throw new UnauthorizedAccessException("Доступ к этому пункту меню запрещён.");
        return new(ReadMenu(row), new(row.GetBoolean(5), row.GetBoolean(6), row.GetBoolean(7), row.GetBoolean(8)));
    }

    private static bool PasswordMatches(string password, string hash, string salt) =>
        CryptographicOperations.FixedTimeEquals(HashPassword(password, Convert.FromHexString(salt)), Convert.FromHexString(hash));

    private static byte[] HashPassword(string password, byte[] salt) =>
        Rfc2898DeriveBytes.Pbkdf2(password, salt, 210_000, HashAlgorithmName.SHA256, 32);

    private static MenuEntry ReadMenu(SqliteDataReader row) =>
        new(row.GetInt64(0), row.IsDBNull(1) ? null : row.GetInt64(1), row.GetString(2),
            StringOrNull(row, 3), StringOrNull(row, 4), SourceForMenu(row.GetInt64(0)));

    private static string? SourceForMenu(long menuId) => menuId switch
    {
        11 => "employee",
        12 => "work_book",
        13 => "position_ref",
        14 => "department",
        21 => "vehicle",
        22 => "vehicle_model",
        23 => "garage",
        31 => "route",
        32 => "vehicle_route_assignment",
        33 => "passenger_flow",
        34 => "cargo_transport",
        41 => "repair",
        42 => "work_performance",
        43 => "maintenance_staff",
        101 => "vehicle_make",
        102 => "vehicle_category",
        103 => "vehicle_state",
        104 => "cargo_type",
        105 => "brigade",
        106 => "work_type",
        107 => "node_type",
        108 => "unit_ref",
        109 => "street",
        110 => "profession_ref",
        111 => "specialty_ref",
        112 => "qualification_ref",
        113 => "personnel_event_type",
        114 => "personnel_document_type",
        115 => "termination_reason",
        116 => "driver_license_category",
        117 => "operation_type",
        201 => "driver",
        202 => "driver_vehicle_assignment",
        203 => "vehicle_usage",
        204 => "vehicle_node",
        205 => "repair_node_usage",
        206 => "personnel_event",
        _ => null
    };

    private static string? StringOrNull(SqliteDataReader row, int index) =>
        row.IsDBNull(index) ? null : row.GetString(index);
}
