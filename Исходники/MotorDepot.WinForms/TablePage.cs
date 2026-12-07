namespace MotorDepot;

public sealed class TablePage : UserControl
{
    private readonly ItemAccess access;
    private readonly RecordGrid grid = new();
    private readonly TextBox search = new() { Width = 222, AccessibleName = "Поиск по таблице", PlaceholderText = "Поиск по таблице" };
    private readonly Label status = Ui.Label("", true);
    private readonly Button add = Ui.Button("&Добавить", true);
    private readonly Button open = Ui.Button("&Открыть");
    private readonly Button delete = Ui.Button("&Удалить");
    private TableData table;

    public TablePage(ItemAccess access)
    {
        this.access = access;
        table = access.ReadTable();
        Dock = DockStyle.Fill;
        Padding = new Padding(25, 20, 25, 14);
        BackColor = Ui.Paper;

        var layout = Ui.Stack(5);
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        Ui.Header(layout, access.Title, access.Rights.Edit || access.Rights.Write
            ? "Поиск по видимым столбцам. Нажмите на заголовок столбца для сортировки."
            : "Режим просмотра. Нажмите на заголовок столбца для сортировки.");

        var toolbar = Ui.Toolbar();
        var refresh = Ui.Button("О&бновить");
        search.Margin = new Padding(0, 4, 13, 4);
        toolbar.Controls.AddRange([search, add, open, delete, refresh]);
        if (access.Entry.Function == "OpenCatalog")
        {
            var print = Ui.Button("&Печать");
            toolbar.Controls.Add(print);
            print.Click += (_, _) => Ui.Try(this, () =>
            {
                access.AssertReadable();
                GridPrint.Preview(this, grid, access.Title);
            });
        }
        add.Enabled = access.Rights.Write;
        open.Text = access.Rights.Edit ? "&Изменить" : "&Открыть";
        layout.Controls.Add(toolbar, 0, 2);
        layout.Controls.Add(grid, 0, 3);
        status.Margin = new Padding(3, 7, 3, 0);
        layout.Controls.Add(status, 0, 4);
        Controls.Add(layout);

        search.TextChanged += (_, _) => ApplySearch();
        refresh.Click += (_, _) => Ui.Try(this, Reload);
        add.Click += (_, _) => Ui.Try(this, () => Edit(null));
        open.Click += (_, _) => Ui.Try(this, () => Edit(grid.SelectedRecord));
        delete.Click += (_, _) => Ui.Try(this, Delete);
        grid.SelectionChanged += (_, _) => UpdateActions();
        grid.CellDoubleClick += (_, e) =>
        {
            if (e.RowIndex >= 0 && grid.SelectedRecord is { } row)
                Ui.Try(this, () => Edit(row));
        };
        ApplySearch();
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        switch (keyData)
        {
            case Keys.Control | Keys.F: search.Focus(); search.SelectAll(); return true;
            case Keys.Control | Keys.N when add.Enabled: add.PerformClick(); return true;
            case Keys.F2 when open.Enabled: open.PerformClick(); return true;
            case Keys.Delete when grid.ContainsFocus && delete.Enabled: delete.PerformClick(); return true;
            case Keys.F5: Ui.Try(this, Reload); return true;
            default: return base.ProcessCmdKey(ref msg, keyData);
        }
    }

    private void ApplySearch()
    {
        grid.ShowTable(table.Data, table.Lookups, search.Text.Trim(),
            column => access.Entry.Source == "vehicle_model" && column.Name == "model_name" ? "Модель" : Catalog.Caption(column.Name));
        status.Text = $"Строк: {grid.Rows.Count} из {table.Data.Rows.Count}";
        UpdateActions();
    }

    private void UpdateActions()
    {
        open.Enabled = grid.SelectedRecord is not null;
        delete.Enabled = open.Enabled && access.Rights.Delete;
    }

    private void Reload()
    {
        table = access.ReadTable();
        ApplySearch();
    }

    private void Edit(object?[]? row)
    {
        using var editor = new RecordDialog(access, table, row);
        if (editor.ShowDialog(this) == DialogResult.OK)
            Reload();
    }

    private void Delete()
    {
        if (grid.SelectedRecord is not { } row ||
            MessageBox.Show(this, "Удалить выбранную запись?", access.Title,
                MessageBoxButtons.YesNo, MessageBoxIcon.Question, MessageBoxDefaultButton.Button2) != DialogResult.Yes)
            return;
        access.DeleteRow(RecordDialog.Key(table, row), row);
        Reload();
    }
}
