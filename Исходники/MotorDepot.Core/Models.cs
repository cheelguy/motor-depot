namespace MotorDepot;

public record Rights(bool Read, bool Write, bool Edit, bool Delete);
public record DataColumn(string Name, string Type, bool Required, bool PrimaryKey, string? DefaultValue);
public record DataSnapshot(IReadOnlyList<DataColumn> Columns, IReadOnlyList<object?[]> Rows);
public record LookupValue(long? Id, string Text);
public record TableData(DataSnapshot Data, IReadOnlyDictionary<string, IReadOnlyList<LookupValue>> Lookups);
public record ParameterOption(string? Value, string Text)
{
    public override string ToString() => Text;
}
public record ReportParameter(string Name, string Caption, string Kind, bool Required, string? DefaultValue,
    IReadOnlyList<ParameterOption> Options);
public record UserAccount(long Id, string Login, string Employee, bool Active)
{
    public override string ToString() => $"{Login} — {Employee}";
}
public record MenuRight(long MenuId, string Section, string Title, Rights Rights);
