using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;

namespace MotorDepot.Documents;

internal sealed class ReportPage : UserControl
{
    private readonly ItemAccess access;
    private DataSnapshot document;
    private readonly RecordGrid grid = new();
    private readonly TextBox search = new() { Width = 222, AccessibleName = "Поиск по результату", PlaceholderText = "Поиск по результату" };
    private readonly Label status = Ui.Label("", true);
    private readonly Button openFile = Ui.Button("Открыть &файл");
    private string? exportedFile;

    public ReportPage(ItemAccess access)
    {
        this.access = access;
        document = access.ReadReport();
        Dock = DockStyle.Fill;
        BackColor = Ui.Paper;
        Padding = new Padding(25, 20, 25, 14);
        var layout = Ui.Stack(6);
        for (var i = 0; i < layout.RowCount; i++)
            layout.RowStyles.Add(new RowStyle(i == 4 ? SizeType.Percent : SizeType.AutoSize, i == 4 ? 100 : 0));

        Ui.Header(layout, access.Title, "Экспорт XLSX сохраняет строки, показанные в таблице, в текущем порядке.");
        var toolbar = Ui.Toolbar();
        var run = Ui.Button("&Выполнить");
        var export = Ui.Button("&Экспорт XLSX", true);
        search.Margin = new Padding(0, 4, 13, 4);
        openFile.Enabled = false;
        toolbar.Controls.AddRange([search, run, export, openFile]);
        layout.Controls.Add(toolbar, 0, 2);
        var sql = new TextBox
        {
            Text = access.ReportQuery(), ReadOnly = true, Dock = DockStyle.Fill, TabStop = true,
            Font = new Font("Consolas", Preferences.FontSize), BackColor = Color.White, ForeColor = Ui.Muted,
            Margin = new Padding(2, 0, 2, 10), AccessibleName = "SQL запроса"
        };
        layout.Controls.Add(sql, 0, 3);
        layout.Controls.Add(grid, 0, 4);
        status.Margin = new Padding(3, 7, 3, 0);
        layout.Controls.Add(status, 0, 5);
        Controls.Add(layout);

        search.TextChanged += (_, _) => Fill();
        run.Click += (_, _) => Ui.Try(this, Reload);
        export.Click += (_, _) => Ui.Try(this, Export);
        openFile.Click += (_, _) => Ui.Try(this, OpenExport);
        Fill();
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        switch (keyData)
        {
            case Keys.Control | Keys.F: search.Focus(); search.SelectAll(); return true;
            case Keys.F5: Ui.Try(this, Reload); return true;
            default: return base.ProcessCmdKey(ref msg, keyData);
        }
    }

    private void Reload()
    {
        document = access.ReadReport();
        Fill();
    }

    private void Fill()
    {
        grid.ShowTable(document, null, search.Text.Trim());
        status.Text = $"Строк: {grid.Rows.Count} из {document.Rows.Count}";
    }

    private void Export()
    {
        using var dialog = new SaveFileDialog
        {
            Title = "Сохранение выходного документа", FileName = access.Title + ".xlsx",
            Filter = "Книга Excel (*.xlsx)|*.xlsx", DefaultExt = "xlsx", AddExtension = true
        };
        if (dialog.ShowDialog(this) != DialogResult.OK)
            return;

        access.AssertReadable();
        var rows = grid.Rows.Cast<DataGridViewRow>().Select(row => (object?[])row.Tag!).ToArray();
        var columns = document.Columns.Select(column => column with { Name = Catalog.Caption(column.Name) }).ToArray();
        Spreadsheet.Save(dialog.FileName, new(columns, rows));
        exportedFile = dialog.FileName;
        openFile.Enabled = true;
        status.Text = $"Сохранено строк: {rows.Length}. Файл: {Path.GetFileName(dialog.FileName)}";
    }

    private void OpenExport()
    {
        if (exportedFile is null)
            return;
        access.AssertReadable();
        if (!File.Exists(exportedFile))
            throw new FileNotFoundException("Сохранённый файл перемещён или удалён.");
        try
        {
            if (ExcelAutomation.TryOpen(exportedFile))
                return;
        }
        catch (COMException)
        {
            // Открытие через связь файлов Windows доступно и при сбое автоматизации Excel.
        }

        try
        {
            using var process = Process.Start(new ProcessStartInfo(exportedFile) { UseShellExecute = true });
        }
        catch (Win32Exception error)
        {
            throw new InvalidOperationException("Не удалось открыть XLSX. Откройте сохранённую книгу из табличного редактора.", error);
        }
    }
}
