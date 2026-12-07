using System.Globalization;

namespace MotorDepot;

public sealed class RecordDialog : Form
{
    private readonly Dictionary<string, Func<string?>> values = new();

    public RecordDialog(ItemAccess access, TableData table, object?[]? record)
    {
        var editable = record is null ? access.Rights.Write : access.Rights.Edit;
        Text = record is null ? "Новая запись" : (editable ? "Изменение записи" : "Просмотр записи");
        StartPosition = FormStartPosition.CenterParent;
        ClientSize = new Size(655, Math.Min(640, 150 + table.Data.Columns.Count * 39));
        MinimumSize = new Size(565, 300);
        BackColor = Ui.Paper;
        ForeColor = Ui.Ink;
        Font = new Font("Segoe UI", Preferences.FontSize);
        ShowInTaskbar = false;
        MinimizeBox = false;
        MaximizeBox = false;
        AutoScaleMode = AutoScaleMode.Dpi;

        var layout = Ui.Stack(4);
        layout.Padding = new Padding(22, 16, 18, 12);
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        Ui.Header(layout, Text, editable
            ? $"{access.Title}. Поля со звёздочкой обязательны. Формат даты ДД.ММ.ГГГГ."
            : access.Title);

        var scroll = new Panel { AutoScroll = true, Dock = DockStyle.Fill };
        var fields = new TableLayoutPanel
        {
            ColumnCount = 2, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink,
            Dock = DockStyle.Top, Padding = new Padding(2, 5, 17, 5)
        };
        fields.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 44));
        fields.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 56));
        for (var index = 0; index < table.Data.Columns.Count; index++)
        {
            var column = table.Data.Columns[index];
            if (column.PrimaryKey)
                continue;
            var raw = record is null ? Catalog.Default(column) : Convert.ToString(record[index], CultureInfo.InvariantCulture);
            table.Lookups.TryGetValue(column.Name, out var options);
            var input = CreateInput(column, raw, options, editable);
            var label = Ui.Label(Catalog.Caption(column.Name) + (column.Required && editable ? " *" : ""));
            label.Anchor = AnchorStyles.Left;
            label.Margin = new Padding(0, 7, 5, 7);
            input.AccessibleName = Catalog.Caption(column.Name);
            input.Dock = DockStyle.Top;
            input.Margin = new Padding(0, 3, 0, 7);
            var row = fields.RowCount++;
            fields.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            fields.Controls.Add(label, 0, row);
            fields.Controls.Add(input, 1, row);
        }

        scroll.Controls.Add(fields);
        layout.Controls.Add(scroll, 0, 2);
        var actions = new FlowLayoutPanel
        {
            AutoSize = true, FlowDirection = FlowDirection.RightToLeft, Dock = DockStyle.Fill,
            Padding = new Padding(0, 10, 0, 0)
        };
        var cancel = Ui.Button(editable ? "Отмена" : "Закрыть");
        cancel.DialogResult = DialogResult.Cancel;
        actions.Controls.Add(cancel);
        CancelButton = cancel;
        if (editable)
        {
            var save = Ui.Button("&Сохранить", true);
            actions.Controls.Add(save);
            AcceptButton = save;
            save.Click += (_, _) => Ui.Try(this, () =>
            {
                access.SaveRow(record is null ? null : Key(table, record),
                    values.ToDictionary(pair => pair.Key, pair => pair.Value()), record);
                DialogResult = DialogResult.OK;
            });
        }

        layout.Controls.Add(actions, 0, 3);
        Controls.Add(layout);
    }

    public static long Key(TableData table, object?[] row)
    {
        for (var index = 0; index < table.Data.Columns.Count; index++)
            if (table.Data.Columns[index].PrimaryKey)
                return (long)row[index]!;
        throw new InvalidOperationException("У записи отсутствует ключ.");
    }

    private Control CreateInput(DataColumn column, string? raw, IReadOnlyList<LookupValue>? options, bool editable)
    {
        if (options is not null)
        {
            var choices = options.ToList();
            if (!column.Required)
                choices.Insert(0, new(null, "— Не указано —"));
            var select = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Enabled = editable };
            select.DisplayMember = nameof(LookupValue.Text);
            select.Items.AddRange(choices.ToArray());
            var id = long.TryParse(raw, out var key) ? key : (long?)null;
            select.SelectedIndex = choices.FindIndex(value => value.Id == id);
            values[column.Name] = () => (select.SelectedItem as LookupValue)?.Id?.ToString(CultureInfo.InvariantCulture);
            return select;
        }

        if (column.Name == "is_active")
        {
            var check = new CheckBox { Checked = raw == "1", Enabled = editable, Text = "Активно", AutoSize = true };
            values[column.Name] = () => check.Checked ? "1" : "0";
            return check;
        }

        var list = Catalog.Choices(column.Name);
        if (list.Length != 0)
        {
            var select = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Enabled = editable };
            if (!column.Required)
                select.Items.Add("");
            select.Items.AddRange(list);
            if (!string.IsNullOrEmpty(raw) && !select.Items.Contains(raw))
                select.Items.Add(raw);
            select.SelectedIndex = select.Items.IndexOf(raw ?? "");
            values[column.Name] = () => select.SelectedItem as string;
            return select;
        }

        if (Catalog.IsDate(column.Name) && DateOnly.TryParseExact(raw, "yyyy-MM-dd", out var date))
            raw = date.ToString("dd.MM.yyyy", CultureInfo.InvariantCulture);
        var text = new TextBox { Text = raw ?? "", ReadOnly = !editable };
        if (Catalog.IsDate(column.Name) && editable)
            text.PlaceholderText = "ДД.ММ.ГГГГ";
        values[column.Name] = () => text.Text;
        return text;
    }
}
