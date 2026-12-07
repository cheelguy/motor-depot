using Microsoft.Data.Sqlite;

namespace MotorDepot;

public static partial class Catalog
{
    // В списки выбора попадают только ключ и подпись, необходимые для заполнения внешнего ключа.
    private static readonly Dictionary<string, (string Key, string Label, string Join)> LookupTables = new()
    {
        ["street"] = ("street_id", "street_type || ' ' || street_name", ""),
        ["personnel_event_type"] = ("event_type_id", "event_type_name", ""),
        ["position_ref"] = ("position_id", "position_name", ""),
        ["profession_ref"] = ("profession_id", "profession_name", ""),
        ["specialty_ref"] = ("specialty_id", "specialty_name", ""),
        ["qualification_ref"] = ("qualification_id", "qualification_name", ""),
        ["personnel_document_type"] = ("document_type_id", "document_type_name", ""),
        ["termination_reason"] = ("termination_reason_id", "reason_name", ""),
        ["driver_license_category"] = ("license_category_id", "code || ' — ' || category_name", ""),
        ["vehicle_category"] = ("vehicle_category_id", "category_name", ""),
        ["vehicle_state"] = ("vehicle_state_id", "state_name", ""),
        ["cargo_type"] = ("cargo_type_id", "cargo_type_name", ""),
        ["work_type"] = ("work_type_id", "work_type_name", ""),
        ["unit_ref"] = ("unit_id", "unit_name || ' (' || symbol || ')'", ""),
        ["node_type"] = ("node_type_id", "node_type_name", ""),
        ["operation_type"] = ("operation_type_id", "operation_name", ""),
        ["department"] = ("department_id", "department_name", ""),
        ["vehicle_make"] = ("make_id", "make_name", ""),
        ["vehicle_model"] = ("s.model_id", "coalesce(m.make_name || ' ', '') || s.model_name", "LEFT JOIN vehicle_make m ON m.make_id = s.make_id"),
        ["employee"] = ("employee_id", "full_name", ""),
        ["personnel_event"] = ("s.event_id", "e.full_name || ' · событие № ' || s.event_id", "JOIN employee e ON e.employee_id = s.employee_id"),
        ["brigade"] = ("brigade_id", "brigade_name", ""),
        ["garage"] = ("garage_id", "garage_name", ""),
        ["route"] = ("route_id", "route_number || coalesce(' — ' || route_name, '')", ""),
        ["vehicle_node"] = ("node_id", "node_name", ""),
        ["driver"] = ("s.driver_id", "e.full_name", "JOIN employee e ON e.employee_id = s.employee_id"),
        ["maintenance_staff"] = ("s.staff_id", "e.full_name", "JOIN employee e ON e.employee_id = s.employee_id"),
        ["vehicle"] = ("vehicle_id", "registration_number", ""),
        ["repair"] = ("s.repair_id", "v.registration_number || ' · ' || s.start_date || ' · ремонт № ' || s.repair_id", "JOIN vehicle v ON v.vehicle_id = s.vehicle_id")
    };

    private static readonly HashSet<string> Registers =
    [
        "employee", "work_book", "personnel_event", "driver", "maintenance_staff", "vehicle", "vehicle_node",
        "driver_vehicle_assignment", "vehicle_route_assignment", "passenger_flow", "vehicle_usage",
        "repair", "work_performance", "repair_node_usage", "cargo_transport"
    ];

    internal static string Table(MenuEntry entry)
    {
        var allowed = (entry.Library, entry.Function) switch
        {
            ("MotorDepot.Operations.dll", "OpenRegister") => entry.Source is not null && Registers.Contains(entry.Source),
            ("MotorDepot.References.dll", "OpenCatalog") => entry.Source is not null &&
                LookupTables.ContainsKey(entry.Source) && !Registers.Contains(entry.Source),
            _ => false
        };
        if (!allowed)
            throw new InvalidOperationException("Для этого пункта не задан справочник или регистр.");
        return ItemAccess.Identifier(entry.Source!);
    }

    internal static Dictionary<string, IReadOnlyList<LookupValue>> Lookups(
        SqliteConnection connection, SqliteTransaction transaction, string table)
    {
        using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = $"PRAGMA foreign_key_list({table})";
        var references = new List<(string Field, string Target)>();
        using (var reader = command.ExecuteReader())
            while (reader.Read())
                references.Add((reader.GetString(3), reader.GetString(2)));

        var result = new Dictionary<string, IReadOnlyList<LookupValue>>();
        foreach (var (field, target) in references)
        {
            var (key, label, join) = LookupTables[target];
            command.CommandText = $"SELECT {key}, {label} FROM {ItemAccess.Identifier(target)} s {join} ORDER BY 2, 1";
            using var choices = command.ExecuteReader();
            var values = new List<LookupValue>();
            while (choices.Read())
                values.Add(new(choices.GetInt64(0), choices.GetString(1)));
            var duplicateLabels = values.GroupBy(x => x.Text).Where(g => g.Count() > 1)
                .Select(g => g.Key).ToHashSet();
            result[field] = values.Select(x => duplicateLabels.Contains(x.Text)
                ? x with { Text = $"{x.Text} (№ {x.Id})" } : x).ToArray();
        }
        return result;
    }

    public static bool IsDate(string name) => name.EndsWith("_date", StringComparison.Ordinal);

    public static string? Default(DataColumn column)
    {
        var value = column.DefaultValue;
        if (value == "CURRENT_DATE" || value is null && column.Required && IsDate(column.Name))
            return DateTime.Today.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);
        if (value is not null)
            return value.Trim('\'');
        return column.Name switch
        {
            "is_active" => "1",
            "passengers_count" => "0",
            _ => null
        };
    }

    public static string[] Choices(string name) => name switch
    {
        "gender" => ["М", "Ж"],
        "transport_kind" => ["пассажирский", "грузовой", "вспомогательный"],
        "street_type" => ["улица", "проспект", "переулок", "площадь", "шоссе", "бульвар", "проезд", "набережная"],
        "state_name" => ["исправен", "в ремонте", "неисправен", "списан"],
        "workplace" => ["основное место работы", "внутреннее совместительство", "внешнее совместительство"],
        _ => []
    };
}
