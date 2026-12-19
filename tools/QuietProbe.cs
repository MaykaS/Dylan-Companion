using System;
using System.Runtime.InteropServices;
using System.Text;

// Opt-in local probe. Only a yes/no exit code leaves this process.
static class QuietProbe
{
    [DllImport("shell32.dll")] static extern int SHQueryUserNotificationState(out int state);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int GetWindowText(IntPtr window, StringBuilder title, int length);
    delegate bool Visitor(IntPtr window, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumWindows(Visitor visit, IntPtr data);

    internal static bool IsMeeting(string title)
    {
        return title.StartsWith("Zoom Meeting", StringComparison.OrdinalIgnoreCase)
            || title.StartsWith("Meet - ", StringComparison.OrdinalIgnoreCase)
            || title.StartsWith("Google Meet - ", StringComparison.OrdinalIgnoreCase)
            || (title.Contains("Microsoft Teams") && (title.Contains("Meeting |") || title.Contains("Call |")));
    }

    static int Main()
    {
        int state;
        if (SHQueryUserNotificationState(out state) == 0 && (state == 3 || state == 4))
            return 1;

        bool meeting = false;
        var title = new StringBuilder(512);
        EnumWindows(delegate(IntPtr window, IntPtr unused) {
            if (!IsWindowVisible(window) || GetWindowText(window, title, title.Capacity) == 0)
                return true;
            meeting = IsMeeting(title.ToString());
            return !meeting;
        }, IntPtr.Zero);
        return meeting ? 1 : 0;
    }
}
