using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

// One pipe, one selected top-level window. Never activate, resize or reorder it.
sealed class WindowBridge
{
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct Point { public int X, Y; }

    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point point);
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr window, int flag);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr window, int flag);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern bool IsWindowEnabled(IntPtr window);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr window);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr window, int index);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder name, int length);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int w, int h, int flags);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int attr, out Rect rect, int size);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int attr, out int value, int size);

    readonly IntPtr handle;
    readonly uint owner, thread;

    internal WindowBridge(int x, int y)
    {
        handle = GetAncestor(WindowFromPoint(new Point { X=x, Y=y }), 2);
        thread = GetWindowThreadProcessId(handle, out owner);
    }

    internal bool Eligible(uint excluded)
    {
        uint pid;
        int cloaked;
        if (thread == 0 || owner == excluded || thread != GetWindowThreadProcessId(handle, out pid) || pid != owner)
            return false;
        var name = new StringBuilder(128);
        GetClassName(handle, name, name.Capacity);
        return IsWindowVisible(handle) && IsWindowEnabled(handle) && !IsIconic(handle) && !IsZoomed(handle)
            && GetWindow(handle, 4) == IntPtr.Zero && name.ToString() != "#32770"
            && (GetWindowLong(handle,-16) & 0x00c00000) == 0x00c00000 // WS_CAPTION
            && (GetWindowLong(handle,-20) & 0x80) == 0 // no tool windows
            && DwmGetWindowAttribute(handle,14,out cloaked,4) == 0 && cloaked == 0;
    }

    internal bool Bounds(out Rect frame)
    {
        return DwmGetWindowAttribute(handle,9,out frame,16)==0 || GetWindowRect(handle,out frame);
    }

    static string Coordinates(Rect r)
    {
        return string.Format("{0} {1} {2} {3}",r.Left,r.Top,r.Right,r.Bottom);
    }

    bool Nudge(uint excluded, string request)
    {
        Rect start, frame;
        if (!Eligible(excluded) || !GetWindowRect(handle,out start) || !Bounds(out frame)) return false;
        if (request!="nudge "+Coordinates(frame)) return false;
        var area = System.Windows.Forms.Screen.FromHandle(handle).WorkingArea;
        if (frame.Left < area.Left || frame.Right > area.Right || frame.Top < area.Top || frame.Bottom > area.Bottom)
            return false;
        int sign = area.Right-frame.Right >= 8 ? 1 : -1;
        if (sign < 0 && frame.Left-area.Left < 8) return false;

        int last = 0;
        foreach (int offset in new[] { 1, 3, 6, 8, 8, 7, 5, 3, 1, 0 })
        {
            Rect now;
            // Hand control back immediately if the owner moved or resized it.
            if (!Eligible(excluded) || !GetWindowRect(handle,out now) || now.Left!=start.Left+last
                || now.Right!=start.Right+last || now.Top!=start.Top || now.Bottom!=start.Bottom) return false;
            bool cancel = GetAsyncKeyState(1)<0 || GetAsyncKeyState(2)<0;
            last = cancel ? 0 : sign*offset;
            if (!SetWindowPos(handle,IntPtr.Zero,start.Left+last,start.Top,0,0,0x0015)) return false;
            if (cancel) return false;
            Thread.Sleep(24);
        }
        return true;
    }

    static void Main(string[] args)
    {
        if (args.Length<3) return;
        SetProcessDpiAwarenessContext(new IntPtr(-4));
        var target = new WindowBridge(int.Parse(args[0]),int.Parse(args[1]));
        uint excluded = uint.Parse(args[2]);
        if (args.Length==4 && target.owner!=uint.Parse(args[3])) return;
        string request;
        while ((request = Console.ReadLine()) != null)
        {
            Rect frame;
            if (!target.Eligible(excluded) || !target.Bounds(out frame)) break;
            if (request!="track" && !target.Nudge(excluded,request)) { Console.WriteLine("blocked"); continue; }
            Console.WriteLine(Coordinates(frame));
        }
    }
}
