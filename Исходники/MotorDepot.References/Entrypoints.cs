namespace MotorDepot.References;

public static class Entrypoints
{
    public static Control OpenCatalog(ItemAccess item) => new TablePage(item);
}
