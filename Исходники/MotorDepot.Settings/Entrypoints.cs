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
