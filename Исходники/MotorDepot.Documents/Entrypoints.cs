namespace MotorDepot.Documents;

public static class Entrypoints
{
    public static Control ShowReport(ItemAccess item) => new ReportPage(item);
}
