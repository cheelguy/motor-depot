using System.Reflection;
using System.Text.RegularExpressions;

namespace MotorDepot;

internal sealed class MainForm : Form
{
    private readonly Database database;
    private readonly Session session;
    private readonly Panel workspace = new() { Dock = DockStyle.Fill };

    // Загруженные функции модулей. Модуль загружается при первом обращении к его пункту меню.
    private static readonly Dictionary<(string Library, string Function), Func<ItemAccess, Control>> Loaded = [];

    public bool SignOut { get; private set; }

    public MainForm(Database database, Session session)
    {
        this.database = database;
        this.session = session;
        Text = "Автопредприятие";
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(1080, 685);
        MinimumSize = new Size(760, 490);
        AutoScaleMode = AutoScaleMode.Dpi;
        BackColor = Ui.Paper;
        Font = new Font("Segoe UI", Preferences.FontSize);
        ForeColor = Ui.Ink;

        var shell = Ui.Stack(3);
        shell.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        shell.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        shell.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        var banner = new TableLayoutPanel
        {
            Dock = DockStyle.Fill, AutoSize = true, ColumnCount = 1,
            Padding = new Padding(23, 10, 15, 10), BackColor = Ui.Ink
        };
        var name = new Label
        {
            AutoSize = true, Text = "Автопредприятие", ForeColor = Color.White, Margin = new Padding(0, 0, 0, 2),
            Font = new Font("Segoe UI", 19, FontStyle.Bold)
        };
        var user = new Label
        {
            AutoSize = true, Text = $"{session.Employee}  /  {session.Role}",
            ForeColor = Color.FromArgb(220, 233, 249), Margin = Padding.Empty
        };
        banner.Controls.Add(name, 0, 0);
        banner.Controls.Add(user, 0, 1);
        shell.Controls.Add(banner, 0, 0);
        var menu = BuildMenu();
        MainMenuStrip = menu;
        shell.Controls.Add(menu, 0, 1);
        shell.Controls.Add(workspace, 0, 2);
        Controls.Add(shell);
        FontChanged += (_, _) => menu.Font = Font;

        var home = Ui.Stack(3);
        home.Padding = new Padding(25, 26, 25, 14);
        home.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        home.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        home.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        Ui.Header(home, "Рабочее место", "Выберите таблицу, документ или раздел справки в меню.");
        workspace.Controls.Add(home);
    }

    private MenuStrip BuildMenu()
    {
        var menu = new MenuStrip { Dock = DockStyle.Fill, Font = Font, BackColor = Color.White, Padding = new Padding(14, 4, 9, 4) };
        var branches = database.Menu(session.Id).Where(entry => entry.ParentId.HasValue)
            .ToLookup(entry => entry.ParentId!.Value);
        foreach (var root in branches[0])
            menu.Items.Add(BuildItem(root));

        var signOut = new ToolStripMenuItem("В&ыход") { ShortcutKeys = Keys.Control | Keys.Shift | Keys.Q };
        signOut.Click += (_, _) =>
        {
            SignOut = true;
            Close();
        };
        menu.Items.Add(signOut);
        return menu;

        ToolStripMenuItem BuildItem(MenuEntry entry)
        {
            var title = entry.ParentId == 0 ? "&" + entry.Title : entry.Title;
            if (entry.Id == 500)
                title = "С&правка";
            var item = new ToolStripMenuItem(title) { Tag = entry.Id };
            if (entry.Library is null)
                foreach (var child in branches[entry.Id])
                    item.DropDownItems.Add(BuildItem(child));
            else
                item.Click += (_, _) => Ui.Try(this, () => Open(entry.Id));
            return item;
        }
    }

    internal void Open(long menuId)
    {
        var item = database.OpenItem(session, menuId);
        var build = Resolve(item.Entry.Library!, item.Entry.Function!);

        if (item.Entry.Function is "ShowAbout" or "ShowContents")
        {
            using var help = Ui.Form(item.Title, item.Entry.Function == "ShowAbout" ? new Size(610, 300) : new Size(860, 480));
            help.Controls.Add(build(item));
            help.ShowDialog(this);
            return;
        }

        var nextPage = build(item);
        while (workspace.Controls.Count != 0)
            workspace.Controls[0].Dispose();
        workspace.Controls.Add(nextPage);
    }

    /// <summary>
    /// Явное связывание с функциональным модулем: DLL загружается во время работы по имени
    /// из таблицы menu, функция находится по имени в классе Entrypoints этого модуля.
    /// </summary>
    private static Func<ItemAccess, Control> Resolve(string library, string function)
    {
        if (Loaded.TryGetValue((library, function), out var cached))
            return cached;
        if (!Regex.IsMatch(library, @"\AMotorDepot\.[A-Za-z]+\.dll\z") || !Regex.IsMatch(function, @"\A[A-Z][A-Za-z]*\z"))
            throw new InvalidOperationException("В меню указано недопустимое имя модуля или функции.");

        var path = Path.Combine(AppContext.BaseDirectory, library);
        if (!File.Exists(path))
            throw new FileNotFoundException($"Не найден модуль {library}. Проверьте комплект программы.", path);
        try
        {
            var assembly = Assembly.LoadFrom(path);
            var type = assembly.GetType(Path.GetFileNameWithoutExtension(library) + ".Entrypoints", throwOnError: true)!;
            var method = type.GetMethod(function, BindingFlags.Public | BindingFlags.Static, [typeof(ItemAccess)]);
            if (method is null || method.ReturnType != typeof(Control))
                throw new InvalidOperationException($"В модуле {library} нет функции {function}.");
            var entry = method.CreateDelegate<Func<ItemAccess, Control>>();
            Loaded[(library, function)] = entry;
            return entry;
        }
        catch (Exception error) when (error is BadImageFormatException or TypeLoadException)
        {
            throw new InvalidOperationException($"Модуль {library} не удалось загрузить.", error);
        }
    }
}
