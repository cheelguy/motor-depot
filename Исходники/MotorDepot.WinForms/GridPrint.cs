using System.Drawing.Printing;

namespace MotorDepot;

internal static class GridPrint
{
    public static void Preview(IWin32Window owner, RecordGrid grid, string title)
    {
        using var document = new PrintDocument { DocumentName = title };
        if (!document.PrinterSettings.IsValid)
        {
            MessageBox.Show(owner, "Для предварительного просмотра добавьте принтер в Windows.", title);
            return;
        }

        using var text = new Font("Segoe UI", 9);
        using var header = new Font("Segoe UI", 12, FontStyle.Bold);
        using var borders = new Pen(Color.LightGray);
        using var format = new StringFormat { Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap };
        var indexes = grid.Columns.Cast<DataGridViewColumn>().OrderBy(column => column.DisplayIndex).Select(c => c.Index).ToArray();
        var columnOffset = 0;
        var rowOffset = 0;
        document.DefaultPageSettings.Landscape = true;
        document.BeginPrint += (_, _) => { columnOffset = 0; rowOffset = 0; };
        document.PrintPage += (_, e) =>
        {
            var canvas = e.Graphics!;
            var area = e.MarginBounds;
            var current = indexes.Skip(columnOffset).Take(5).ToArray();
            var width = area.Width / (float)current.Length;
            var height = text.GetHeight(canvas) * 2;
            var y = area.Top + header.GetHeight(canvas) * 2;
            canvas.DrawString(title, header, Brushes.Black, area.Location);
            DrawRow(current.Select(index => grid.Columns[index].HeaderText), shaded: true);
            while (rowOffset < grid.Rows.Count && y + height < area.Bottom)
            {
                var row = grid.Rows[rowOffset++];
                DrawRow(current.Select(index => row.Cells[index].FormattedValue?.ToString() ?? ""), shaded: false);
            }
            if (rowOffset >= grid.Rows.Count)
            {
                rowOffset = 0;
                columnOffset += current.Length;
            }
            e.HasMorePages = columnOffset < indexes.Length;

            void DrawRow(IEnumerable<string> values, bool shaded)
            {
                var x = (float)area.Left;
                foreach (var value in values)
                {
                    var cell = new RectangleF(x, y, width, height);
                    if (shaded)
                        canvas.FillRectangle(Brushes.Gainsboro, cell);
                    canvas.DrawRectangle(borders, cell.X, cell.Y, cell.Width, cell.Height);
                    canvas.DrawString(value, text, Brushes.Black,
                        new RectangleF(cell.X + 3, cell.Y + 3, cell.Width - 6, cell.Height - 6), format);
                    x += width;
                }
                y += height;
            }
        };
        using var preview = new PrintPreviewDialog { Document = document, Width = 960, Height = 680 };
        preview.ShowDialog(owner);
    }
}
