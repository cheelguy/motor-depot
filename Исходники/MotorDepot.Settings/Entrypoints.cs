namespace MotorDepot.Settings;

public static class Entrypoints
{
    public static Control OpenSettings(ItemAccess item)
    {
        var page = Page(item.Title, "Размер шрифта применяется к меню и рабочим формам.");
        var actions = Ui.Toolbar();
        var caption = Ui.Label("Размер шрифта", true);
        caption.Margin = new Padding(0, 8, 12, 0);
        var sizes = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 96 };
        sizes.Items.AddRange([10, 12, 14]);
        sizes.SelectedItem = Preferences.FontSize;
        sizes.Margin = new Padding(0, 4, 12, 0);
        var apply = Ui.Button("&Применить", true);
        actions.Controls.AddRange([caption, sizes, apply]);
        page.Controls.Add(actions, 0, 2);
        var status = Ui.Label("", true);
        page.Controls.Add(status, 0, 3);
        apply.Click += (_, _) => Ui.Try(page, () =>
        {
            item.AssertReadable();
            Preferences.Save((int)sizes.SelectedItem!);
            status.Text = "Настройка сохранена.";
            if (page.FindForm() is Form form)
                form.Font = new Font("Segoe UI", Preferences.FontSize);
        });
        return page;
    }

    public static Control ChangePassword(ItemAccess item)
    {
        var page = Page(item.Title, "Введите текущий пароль и новый пароль длиной от 8 символов.");
        var fields = new TableLayoutPanel { ColumnCount = 2, AutoSize = true, Dock = DockStyle.Top, MaximumSize = new Size(565, 0) };
        fields.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 44));
        fields.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 56));
        TextBox PasswordField(string title, int row)
        {
            var label = Ui.Label(title);
            label.Anchor = AnchorStyles.Left;
            var control = new TextBox { UseSystemPasswordChar = true, MaxLength = 256, AccessibleName = title, Dock = DockStyle.Fill };
            control.Margin = new Padding(0, 4, 0, 8);
            fields.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            fields.Controls.Add(label, 0, row);
            fields.Controls.Add(control, 1, row);
            return control;
        }

        var current = PasswordField("Текущий пароль", 0);
        var next = PasswordField("Новый пароль", 1);
        var repeat = PasswordField("Повторите новый пароль", 2);
        var save = Ui.Button("&Сохранить", true);
        fields.Controls.Add(save, 1, 3);
        var status = Ui.Label("", true);
        page.Controls.Add(fields, 0, 2);
        page.Controls.Add(status, 0, 3);
        save.Click += (_, _) => Ui.Try(page, () =>
        {
            if (next.Text != repeat.Text)
                throw new ArgumentException("Новые пароли не совпадают.");
            item.ChangePassword(current.Text, next.Text);
            current.Clear();
            next.Clear();
            repeat.Clear();
            status.Text = "Пароль изменён.";
        });
        return page;
    }

    /// <summary>
    /// Настройка прав пользователей: для выбранного пользователя показываются все команды меню
    /// с флагами чтения, добавления, изменения и удаления.
    /// </summary>
    public static Control ManageRights(ItemAccess item)
    {
        var page = Page(item.Title, item.Rights.Edit
            ? "Выберите пользователя и отметьте права на команды меню. Без чтения остальные права не выдаются."
            : "Режим просмотра: права можно только посмотреть.");
        var actions = Ui.Toolbar();
        var caption = Ui.Label("Пользователь", true);
        caption.Margin = new Padding(0, 8, 12, 0);
        var users = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 380, AccessibleName = "Пользователь" };
        users.Margin = new Padding(0, 4, 12, 0);
        var save = Ui.Button("&Сохранить", true);
        var reload = Ui.Button("&Отменить изменения");
        save.Enabled = item.Rights.Edit;
        actions.Controls.AddRange([caption, users, save, reload]);
        page.Controls.Add(actions, 0, 2);
        var status = Ui.Label("", true);
        status.Margin = new Padding(3, 4, 3, 6);
        page.Controls.Add(status, 0, 3);

        var grid = new DataGridView
        {
            Dock = DockStyle.Fill, BackgroundColor = Color.White, BorderStyle = BorderStyle.FixedSingle,
            GridColor = Color.FromArgb(221, 229, 239), CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal,
            RowHeadersVisible = false, AllowUserToAddRows = false, AllowUserToDeleteRows = false,
            AllowUserToResizeRows = false, SelectionMode = DataGridViewSelectionMode.CellSelect, MultiSelect = false,
            EnableHeadersVisualStyles = false, AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
            ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.AutoSize,
            ReadOnly = !item.Rights.Edit, AccessibleName = "Права на команды меню"
        };
        grid.ColumnHeadersDefaultCellStyle.BackColor = Color.FromArgb(230, 237, 247);
        grid.ColumnHeadersDefaultCellStyle.ForeColor = Ui.Ink;
        grid.DefaultCellStyle.SelectionBackColor = Color.FromArgb(214, 230, 249);
        grid.DefaultCellStyle.SelectionForeColor = Ui.Ink;
        grid.RowTemplate.Height = Math.Max(27, Preferences.FontSize * 2 + 7);
        grid.Columns.Add(new DataGridViewTextBoxColumn { HeaderText = "Раздел", ReadOnly = true, FillWeight = 34, SortMode = DataGridViewColumnSortMode.NotSortable });
        grid.Columns.Add(new DataGridViewTextBoxColumn { HeaderText = "Команда", ReadOnly = true, FillWeight = 38, SortMode = DataGridViewColumnSortMode.NotSortable });
        string[] flags = ["Чтение", "Добавление", "Изменение", "Удаление"];
        foreach (var flag in flags)
            grid.Columns.Add(new DataGridViewCheckBoxColumn { HeaderText = flag, FillWeight = 12 });
        page.Controls.Add(grid, 0, 4);

        IReadOnlyList<MenuRight> shown = [];
        var dirty = false;
        var loading = false;

        void Show(UserAccount user)
        {
            loading = true;
            try
            {
                shown = item.UserRights(user.Id);
                grid.Rows.Clear();
                foreach (var right in shown)
                {
                    var index = grid.Rows.Add(right.Section, right.Title,
                        right.Rights.Read, right.Rights.Write, right.Rights.Edit, right.Rights.Delete);
                    grid.Rows[index].Tag = right;
                }
                dirty = false;
                var granted = shown.Count(right => right.Rights.Read);
                status.Text = $"{user.Login}: доступно {granted} из {shown.Count} команд" +
                              (user.Active ? "." : ". Учётная запись отключена.");
            }
            finally
            {
                loading = false;
            }
        }

        List<MenuRight> Edited() => grid.Rows.Cast<DataGridViewRow>()
            .Select(row => (MenuRight)row.Tag! with
            {
                Rights = new(Checked(row, 2), Checked(row, 3), Checked(row, 4), Checked(row, 5))
            })
            .ToList();

        static bool Checked(DataGridViewRow row, int column) => row.Cells[column].Value is true;

        // Флажок применяется сразу, а не после ухода из ячейки.
        grid.CurrentCellDirtyStateChanged += (_, _) =>
        {
            if (grid.IsCurrentCellDirty)
                grid.CommitEdit(DataGridViewDataErrorContexts.Commit);
        };
        grid.CellValueChanged += (_, e) =>
        {
            if (loading || e.RowIndex < 0 || e.ColumnIndex < 2)
                return;
            loading = true;
            var row = grid.Rows[e.RowIndex];
            if (e.ColumnIndex == 2 && !Checked(row, 2))
                for (var i = 3; i <= 5; i++)
                    row.Cells[i].Value = false;      // без чтения остальные права снимаются
            else if (e.ColumnIndex > 2 && Checked(row, e.ColumnIndex))
                row.Cells[2].Value = true;           // добавление, изменение и удаление требуют чтения
            loading = false;
            dirty = true;
            status.Text = "Есть несохранённые изменения.";
        };

        UserAccount? selected = null;
        users.SelectedIndexChanged += (_, _) => Ui.Try(page, () =>
        {
            if (users.SelectedItem is not UserAccount user || user == selected)
                return;
            if (dirty && MessageBox.Show(page, "Изменения прав не сохранены. Перейти к другому пользователю?",
                    item.Title, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
            {
                users.SelectedItem = selected;
                return;
            }
            selected = user;
            Show(user);
        });
        save.Click += (_, _) => Ui.Try(page, () =>
        {
            if (selected is null)
                return;
            grid.EndEdit();
            var changed = grid.Rows.Cast<DataGridViewRow>().Zip(Edited(), (row, right) => (Before: (MenuRight)row.Tag!, After: right))
                .Where(pair => pair.After != pair.Before).Select(pair => pair.After).ToList();
            if (changed.Count == 0)
            {
                status.Text = "Изменений нет.";
                return;
            }
            item.SaveUserRights(selected.Id, shown, changed);
            Show(selected);
            status.Text += $" Сохранено изменений: {changed.Count}.";
        });
        reload.Click += (_, _) => Ui.Try(page, () =>
        {
            if (selected is not null)
                Show(selected);
        });

        foreach (var user in item.Users())
            users.Items.Add(user);
        if (users.Items.Count > 0)
            users.SelectedIndex = 0;
        return page;
    }

    private static TableLayoutPanel Page(string title, string detail)
    {
        var page = Ui.Stack(5);
        page.Padding = new Padding(25, 20, 25, 14);
        for (var i = 0; i < 5; i++)
            page.RowStyles.Add(new RowStyle(i == 4 ? SizeType.Percent : SizeType.AutoSize, i == 4 ? 100 : 0));
        Ui.Header(page, title, detail);
        return page;
    }
}
