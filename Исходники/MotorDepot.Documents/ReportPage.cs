using System.ComponentModel;
using System.Diagnostics;
using System.Globalization;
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
    private readonly List<(ReportParameter Parameter, Control Input)> inputs = [];
    private string? exportedFile;

    public ReportPage(ItemAccess access)
    {
        this.access = access;
        var parameters = access.ReportParameters();
        Dock = DockStyle.Fill;
        BackColor = Ui.Paper;
        Padding = new Padding(25, 20, 25, 14);
        var layout = Ui.Stack(7);
        for (var i = 0; i < layout.RowCount; i++)
            layout.RowStyles.Add(new RowStyle(i == 5 ? SizeType.Percent : SizeType.AutoSize, i == 5 ? 100 : 0));
        // Запрос с параметрами занимает несколько строк, поэтому для него отводится окно с прокруткой.
        if (parameters.Count > 0)
            layout.RowStyles[4] = new RowStyle(SizeType.Absolute, 110);

        Ui.Header(layout, access.Title, parameters.Count == 0
            ? "Экспорт XLSX сохраняет строки, показанные в таблице, в текущем порядке."
            : "Задайте параметры и нажмите «Выполнить». Экспорт XLSX сохраняет показанные строки в текущем порядке.");
        if (parameters.Count > 0)
        {
            var filters = Ui.Toolbar();
            foreach (var parameter in parameters)
            {
                var caption = Ui.Label(parameter.Caption);
                caption.Margin = new Padding(0, 8, 6, 0);
                var input = Input(parameter);
                input.Margin = new Padding(0, 4, 16, 4);
                filters.Controls.AddRange([caption, input]);
                inputs.Add((parameter, input));
            }
            layout.Controls.Add(filters, 0, 2);
        }

        var toolbar = Ui.Toolbar();
        var run = Ui.Button("&Выполнить");
        var export = Ui.Button("&Экспорт XLSX", true);
        search.Margin = new Padding(0, 4, 13, 4);
        openFile.Enabled = false;
        toolbar.Controls.AddRange([search, run, export, openFile]);
        layout.Controls.Add(toolbar, 0, 3);
        var sql = new TextBox
        {
            Text = access.ReportQuery().Trim().ReplaceLineEndings("\r\n"), ReadOnly = true, Dock = DockStyle.Fill, TabStop = true,
            Multiline = parameters.Count > 0, ScrollBars = ScrollBars.Vertical,
            Font = new Font("Consolas", Preferences.FontSize), BackColor = Color.White, ForeColor = Ui.Muted,
            Margin = new Padding(2, 0, 2, 10), AccessibleName = "SQL запроса"
        };
        layout.Controls.Add(sql, 0, 4);
        layout.Controls.Add(grid, 0, 5);
        status.Margin = new Padding(3, 7, 3, 0);
        layout.Controls.Add(status, 0, 6);
        Controls.Add(layout);

        document = access.ReadReport(Values());
        search.TextChanged += (_, _) => Fill();
        run.Click += (_, _) => Ui.Try(this, Reload);
        export.Click += (_, _) => Ui.Try(this, Export);
        openFile.Click += (_, _) => Ui.Try(this, OpenExport);
        Fill();
    }

    private static Control Input(ReportParameter parameter)
    {
        if (parameter.Kind == "date")
        {
            var picker = new DateTimePicker
            {
                Format = DateTimePickerFormat.Custom, CustomFormat = "dd.MM.yyyy", Width = 130,
                ShowCheckBox = !parameter.Required, AccessibleName = parameter.Caption
            };
            if (DateTime.TryParseExact(parameter.DefaultValue, "yyyy-MM-dd", CultureInfo.InvariantCulture,
                    DateTimeStyles.None, out var value))
                picker.Value = value;
            else if (!parameter.Required)
                picker.Checked = false;
            return picker;
        }

        var box = new ComboBox
        {
            DropDownStyle = ComboBoxStyle.DropDownList, Width = 270, AccessibleName = parameter.Caption
        };
        // Необязательный параметр можно не задавать: тогда отбор по нему не выполняется.
        if (!parameter.Required)
            box.Items.Add(new ParameterOption(null, "(все)"));
        foreach (var option in parameter.Options)
            box.Items.Add(option);
        box.SelectedItem = box.Items.Cast<ParameterOption>().FirstOrDefault(option => option.Value == parameter.DefaultValue);
        if (box.SelectedIndex < 0 && box.Items.Count > 0)
            box.SelectedIndex = 0;
        return box;
    }

    private Dictionary<string, string?> Values() => inputs.ToDictionary(
        pair => pair.Parameter.Name,
        pair => pair.Input switch
        {
            DateTimePicker { ShowCheckBox: true, Checked: false } => null,
            DateTimePicker picker => picker.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            ComboBox box => (box.SelectedItem as ParameterOption)?.Value,
            _ => null
        });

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
        document = access.ReadReport(Values());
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
