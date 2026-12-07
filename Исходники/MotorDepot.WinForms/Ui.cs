using Microsoft.Data.Sqlite;

namespace MotorDepot;

public static class Ui
{
    public static readonly Color Ink = Color.FromArgb(24, 43, 65);
    public static readonly Color Blue = Color.FromArgb(31, 83, 143);
    public static readonly Color Paper = Color.FromArgb(244, 247, 251);
    public static readonly Color Muted = Color.FromArgb(77, 99, 125);

    public static Form Form(string title, Size size)
    {
        var form = new Form
        {
            Text = title, StartPosition = FormStartPosition.CenterParent, ClientSize = size,
            Font = new Font("Segoe UI", Preferences.FontSize), BackColor = Paper, ForeColor = Ink,
            AutoScaleMode = AutoScaleMode.Dpi, ShowInTaskbar = false
        };
        return form;
    }

    public static Button Button(string title, bool primary = false)
    {
        var button = new Button
        {
            Text = title, AutoSize = true, MinimumSize = new Size(94, 33),
            Padding = new Padding(9, 2, 9, 2), FlatStyle = FlatStyle.Flat,
            BackColor = primary ? Blue : Color.White,
            ForeColor = primary ? Color.White : Ink,
            Margin = new Padding(0, 0, 8, 0), UseVisualStyleBackColor = false
        };
        button.FlatAppearance.BorderColor = primary ? Blue : Color.FromArgb(198, 210, 225);
        return button;
    }

    public static Label Label(string text, bool muted = false) =>
        new() { Text = text, ForeColor = muted ? Muted : Ink, AutoSize = true };

    public static FlowLayoutPanel Toolbar() =>
        new() { Dock = DockStyle.Fill, AutoSize = true, WrapContents = true, Padding = new Padding(0, 4, 0, 9) };

    public static TableLayoutPanel Stack(int rows)
    {
        var layout = new TableLayoutPanel { RowCount = rows, ColumnCount = 1, Dock = DockStyle.Fill };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        return layout;
    }

    public static void Header(TableLayoutPanel layout, string title, string description)
    {
        var label = Label(title);
        label.Font = new Font("Segoe UI", Preferences.FontSize + 9, FontStyle.Bold);
        label.Margin = new Padding(0, 0, 0, 4);
        var detail = Label(description, true);
        detail.Margin = new Padding(0, 0, 0, 13);
        layout.Controls.Add(label, 0, 0);
        layout.Controls.Add(detail, 0, 1);
    }

    public static string Error(Exception error) => error switch
    {
        SqliteException { SqliteExtendedErrorCode: 787 } =>
            "Нельзя выполнить операцию. Запись используется в связанных данных или связанная запись удалена.",
        SqliteException { SqliteExtendedErrorCode: 2067 or 1555 } =>
            "Запись с таким уникальным значением уже существует.",
        SqliteException { SqliteExtendedErrorCode: 275 } =>
            "Значения не соответствуют правилам базы. Проверьте диапазоны, даты и формат полей.",
        SqliteException { SqliteErrorCode: 19 } sqlite => ConstraintError(sqlite),
        SqliteException { SqliteErrorCode: 5 or 6 } =>
            "База занята другим процессом. Повторите операцию.",
        SqliteException { SqliteErrorCode: 8 or 14 } =>
            "Не удалось открыть базу для записи. Проверьте доступ к рабочей папке.",
        SqliteException => "Ошибка SQLite. Операция не завершена.",
        _ => error.Message
    };

    private static string ConstraintError(SqliteException error)
    {
        if (error.SqliteExtendedErrorCode == 1811)
        {
            var start = error.Message.IndexOf('\'');
            var end = error.Message.LastIndexOf('\'');
            if (start >= 0 && end > start)
                return error.Message[(start + 1)..end];
        }
        return "Операция нарушает ограничение базы. Проверьте обязательные поля и связи.";
    }

    public static void Try(IWin32Window owner, Action action)
    {
        try { action(); }
        catch (Exception error) when (error is SqliteException or IOException or UnauthorizedAccessException
                                      or InvalidOperationException or ArgumentException)
        {
            MessageBox.Show(owner, Error(error), "Автопредприятие", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
    }
}

public static class Preferences
{
    public static string DirectoryPath { get; } = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MotorDepot");

    public static int FontSize { get; private set; } = 10;

    public static void Load()
    {
        var file = Path.Combine(DirectoryPath, "font.txt");
        if (File.Exists(file) && int.TryParse(File.ReadAllText(file), out var size) && size is 10 or 12 or 14)
            FontSize = size;
    }

    public static void Save(int value)
    {
        Directory.CreateDirectory(DirectoryPath);
        File.WriteAllText(Path.Combine(DirectoryPath, "font.txt"), value.ToString());
        FontSize = value;
    }
}
