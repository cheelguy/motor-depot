using System.Runtime.InteropServices;

namespace MotorDepot.Documents;

internal static class ExcelAutomation
{
    public static bool TryOpen(string path)
    {
        var type = Type.GetTypeFromProgID("Excel.Application");
        if (type is null)
            return false;

        dynamic? excel = null;
        dynamic? workbooks = null;
        object? workbook = null;
        var opened = false;
        try
        {
            excel = Activator.CreateInstance(type);
            if (excel is null)
                return false;
            workbooks = excel.Workbooks;
            workbook = workbooks.Open(path, 0, false);
            excel.Visible = true;
            opened = true;
            return true;
        }
        finally
        {
            if (!opened && excel is not null)
            {
                try { excel.Quit(); }
                catch (COMException) { }
            }
            if (workbook is not null)
                Marshal.ReleaseComObject(workbook);
            if (workbooks is not null)
                Marshal.ReleaseComObject(workbooks);
            if (excel is not null)
                Marshal.ReleaseComObject(excel);
        }
    }
}
