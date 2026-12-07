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
    public SqliteConnection Connect()
    {
        var connection = new SqliteConnection(new SqliteConnectionStringBuilder
        {
            DataSource = path, Mode = SqliteOpenMode.ReadWrite, ForeignKeys = true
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
            SELECT v.menu_id, v.parent_id, v.item_name, v.dll_name, v.function_name, v.source_name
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
            SELECT m.menu_id, m.parent_id, m.item_name, m.dll_name, m.function_name, m.source_name,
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
        return new(ReadMenu(row), new(row.GetBoolean(6), row.GetBoolean(7), row.GetBoolean(8), row.GetBoolean(9)));
    }

    private static bool PasswordMatches(string password, string hash, string salt) =>
        CryptographicOperations.FixedTimeEquals(HashPassword(password, Convert.FromHexString(salt)), Convert.FromHexString(hash));

    private static byte[] HashPassword(string password, byte[] salt) =>
        Rfc2898DeriveBytes.Pbkdf2(password, salt, 210_000, HashAlgorithmName.SHA256, 32);

    private static MenuEntry ReadMenu(SqliteDataReader row) =>
        new(row.GetInt64(0), row.IsDBNull(1) ? null : row.GetInt64(1), row.GetString(2),
            StringOrNull(row, 3), StringOrNull(row, 4), StringOrNull(row, 5));

    private static string? StringOrNull(SqliteDataReader row, int index) =>
        row.IsDBNull(index) ? null : row.GetString(index);
}
