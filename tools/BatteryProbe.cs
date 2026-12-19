using System.Runtime.InteropServices;

static class BatteryProbe
{
    [StructLayout(LayoutKind.Sequential)]
    struct Power
    {
        public byte Online, Flags, Percent, Saver;
        public int Life, FullLife;
    }

    [DllImport("kernel32.dll")]
    static extern bool GetSystemPowerStatus(out Power power);

    static int Main()
    {
        Power p;
        if (!GetSystemPowerStatus(out p) || p.Online > 1 || p.Percent > 100 || (p.Flags & 128) != 0)
            return 0;
        // Reserve zero and ordinary error codes for unavailable data.
        return (p.Online == 1 ? 130 : 10) + p.Percent;
    }
}
