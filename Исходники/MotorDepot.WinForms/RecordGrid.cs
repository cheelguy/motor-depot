using System.Globalization;

namespace MotorDepot;

public sealed class RecordGrid : DataGridView
{
    public RecordGrid()
    {
        Dock = DockStyle.Fill;
        BackgroundColor = Color.White;
        BorderStyle = BorderStyle.FixedSingle;
        GridColor = Color.FromArgb(221, 229, 239);
        CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal;
        RowHeadersVisible = false;
        SelectionMode = DataGridViewSelectionMode.FullRowSelect;
        MultiSelect = false;
        ReadOnly = true;
        AllowUserToAddRows = false;
        AllowUserToDeleteRows = false;
        AllowUserToResizeRows = false;
        EnableHeadersVisualStyles = false;
        ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.AutoSize;
        ColumnHeadersDefaultCellStyle.BackColor = Color.FromArgb(230, 237, 247);
        ColumnHeadersDefaultCellStyle.ForeColor = Ui.Ink;
        ColumnHeadersDefaultCellStyle.Padding = new Padding(5, 5, 5, 5);
        DefaultCellStyle.Padding = new Padding(5, 2, 5, 2);
        DefaultCellStyle.SelectionBackColor = Color.FromArgb(214, 230, 249);
        DefaultCellStyle.SelectionForeColor = Ui.Ink;
        AlternatingRowsDefaultCellStyle.BackColor = Color.FromArgb(248, 250, 253);
        RowTemplate.Height = Math.Max(29, Preferences.FontSize * 2 + 9);
    }

    public object?[]? SelectedRecord => CurrentRow?.Tag as object?[];

    public void ShowTable(DataSnapshot snapshot,
        IReadOnlyDictionary<string, IReadOnlyList<LookupValue>>? lookups, string search,
        Func<DataColumn, string>? caption = null)
    {
        var displayLookups = lookups?.ToDictionary(pair => pair.Key,
            pair => pair.Value.Where(option => option.Id.HasValue).ToDictionary(option => option.Id!.Value, option => option.Text));
        var sortName = SortedColumn?.Name;
        var sortDirection = SortOrder;
        Columns.Clear();
        var visible = new List<int>();
        for (var i = 0; i < snapshot.Columns.Count; i++)
        {
            var field = snapshot.Columns[i];
            if (field.PrimaryKey)
                continue;
            var label = caption?.Invoke(field) ?? Catalog.Caption(field.Name);
            visible.Add(i);
            Columns.Add(new DataGridViewTextBoxColumn
            {
                Name = Key(i), HeaderText = label, MinimumWidth = 90,
                SortMode = DataGridViewColumnSortMode.Automatic,
                AutoSizeMode = DataGridViewAutoSizeColumnMode.DisplayedCells
            });
        }

        var culture = CultureInfo.GetCultureInfo("ru-RU");
        foreach (var record in snapshot.Rows)
        {
            var values = visible.Select(i => DisplayValue(record[i], snapshot.Columns[i], displayLookups)).ToArray();
            if (search.Length > 0 && !values.Any(value => culture.CompareInfo.IndexOf(
                    Convert.ToString(value, culture) ?? "", search, CompareOptions.IgnoreCase) >= 0))
                continue;
            var row = Rows[Rows.Add()];
            for (var column = 0; column < values.Length; column++)
                row.Cells[column].Value = values[column];
            row.Tag = record;
        }

        foreach (DataGridViewColumn column in Columns)
        {
            column.Width = Math.Min(column.Width, 320);
            column.AutoSizeMode = DataGridViewAutoSizeColumnMode.None;
        }
        if (sortName is not null && Columns[sortName] is { } sortColumn && Rows.Count > 0)
            Sort(sortColumn, sortDirection == SortOrder.Descending
                ? System.ComponentModel.ListSortDirection.Descending : System.ComponentModel.ListSortDirection.Ascending);
        if (Rows.Count > 0)
            CurrentCell = Rows[0].Cells[0];
    }

    private static string Key(int index) => "col" + index;

    private static object? DisplayValue(object? raw, DataColumn column,
        Dictionary<string, Dictionary<long, string>>? lookups)
    {
        if (raw is null)
            return null;
        if (lookups?.TryGetValue(column.Name, out var labels) == true && raw is long id)
            return labels.GetValueOrDefault(id, $"Недоступная запись № {id}");
        if (column.Name == "is_active")
            return Catalog.Display(raw, column);
        if (raw is long or double)
            return raw;
        return Catalog.Display(raw, column);
    }

    protected override void OnSortCompare(DataGridViewSortCompareEventArgs e)
    {
        if (e.CellValue1 is null || e.CellValue2 is null)
        {
            e.SortResult = e.CellValue1 is null ? (e.CellValue2 is null ? 0 : -1) : 1;
            e.Handled = true;
        }
        else if (e.CellValue1 is long firstNumber && e.CellValue2 is long secondNumber)
        {
            e.SortResult = firstNumber.CompareTo(secondNumber);
            e.Handled = true;
        }
        else if ((e.CellValue1 is long or double) && (e.CellValue2 is long or double))
        {
            e.SortResult = Convert.ToDouble(e.CellValue1).CompareTo(Convert.ToDouble(e.CellValue2));
            e.Handled = true;
        }
        else if (e.CellValue1 is string left && e.CellValue2 is string right)
        {
            var culture = CultureInfo.GetCultureInfo("ru-RU");
            if (DateOnly.TryParseExact(left, "dd.MM.yyyy", out var first) &&
                DateOnly.TryParseExact(right, "dd.MM.yyyy", out var second))
                e.SortResult = first.CompareTo(second);
            else
                e.SortResult = culture.CompareInfo.Compare(left, right, CompareOptions.IgnoreCase);
            e.Handled = true;
        }
        base.OnSortCompare(e);
    }
}
