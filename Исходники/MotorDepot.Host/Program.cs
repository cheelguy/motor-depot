namespace MotorDepot;

internal static class Program
{
    [STAThread]
    private static void Main(string[] args)
    {
        ApplicationConfiguration.Initialize();
        try
        {
            Preferences.Load();
            var database = new Database(DatabasePath(args));
            // Рабочая копия базы от прежней версии программы дополняется запросами по заданию
            // и пунктом настройки прав пользователей.
            var seed = Path.Combine(AppContext.BaseDirectory, "Seed");
            database.Upgrade(Path.Combine(seed, "03_Запросы_по_заданию.sql"),
                "SELECT count(*) FROM sqlite_master WHERE type = 'table' AND name = 'report_query'");
            database.Upgrade(Path.Combine(seed, "04_Права_пользователей.sql"),
                "SELECT count(*) FROM menu WHERE menu_id = 403");
            database.Upgrade(Path.Combine(seed, "05_Проверки_данных.sql"),
                "SELECT count(*) FROM sqlite_master WHERE type = 'trigger' AND name = 'trg_employee_valid_bi'");
            while (true)
            {
                using var login = new LoginForm(database);
                if (login.ShowDialog() != DialogResult.OK || login.Session is not { } session)
                    return;

                using var main = new MainForm(database, session);
                main.ShowDialog();
                if (!main.SignOut)
                    return;
            }
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException or
                                      Microsoft.Data.Sqlite.SqliteException or InvalidOperationException or ArgumentException)
        {
            MessageBox.Show(Ui.Error(error), "Автопредприятие", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
    }

    private static string DatabasePath(string[] args)
    {
        if (args is ["--db", var path])
            return Path.GetFullPath(path);
        if (args.Length != 0)
            throw new ArgumentException("Формат запуска: MotorDepot.exe [--db путь_к_базе].");

        Directory.CreateDirectory(Preferences.DirectoryPath);
        var target = Path.Combine(Preferences.DirectoryPath, "lab6.db");
        if (File.Exists(target))
            return target;

        var seed = Path.Combine(AppContext.BaseDirectory, "Seed", "lab6.db");
        var temporary = Path.Combine(Preferences.DirectoryPath, $"seed-{Guid.NewGuid():N}.tmp");
        try
        {
            File.Copy(seed, temporary);
            try { File.Move(temporary, target); }
            catch (IOException) when (File.Exists(target)) { }
        }
        finally
        {
            File.Delete(temporary);
        }
        return target;
    }
}
