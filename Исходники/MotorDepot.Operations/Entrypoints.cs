namespace MotorDepot.Operations;

public static class Entrypoints
{
    public static Control OpenRegister(ItemAccess item) => new TablePage(item);
}
