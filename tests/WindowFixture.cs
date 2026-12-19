using System;
using System.Drawing;
using System.Threading;
using System.Windows.Forms;
using System.Runtime.InteropServices;

// Only this disposable form can be touched during the integration test.
static class WindowFixture
{
    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);

    [STAThread]
    static void Main()
    {
        SetProcessDpiAwarenessContext(new IntPtr(-4));
        var area = Screen.PrimaryScreen.WorkingArea;
        var form = new Form {
            StartPosition = FormStartPosition.Manual, Text = "Dylan window test",
            Bounds = new Rectangle(area.Left+60, area.Top+area.Height/2, Math.Min(760, area.Width-180), 220),
            BackColor = Color.FromArgb(43,65,74)
        };
        form.Shown += delegate {
            var initial = form.Bounds;
            int peak = 0;
            form.Move += delegate { peak = Math.Max(peak,Math.Abs(form.Left-initial.Left)); };
            Console.WriteLine("ready");
            var reader = new Thread(delegate() {
                while (true) {
                    string cmd = Console.ReadLine();
                    form.BeginInvoke(new Action(delegate {
                        switch (cmd) {
                            case "unchanged": Console.WriteLine(peak==0 ? "ok" : "moved"); break;
                            case "verify": Console.WriteLine(peak==8 && form.Bounds==initial && Form.ActiveForm==form ? "ok" : "failed "+peak+" "+form.Bounds); break;
                            case "move": form.Left += 30; form.Width -= 20; initial = form.Bounds; peak = 0; break;
                            case "restore": form.WindowState = FormWindowState.Normal; break;
                            case "max": form.WindowState = FormWindowState.Maximized; break;
                            case "min": form.WindowState = FormWindowState.Minimized; break;
                            default: form.Close(); break;
                        }
                    }));
                    if (cmd==null || cmd=="quit") break;
                }
            });
            reader.IsBackground = true;
            reader.Start();
        };
        var watchdog = new System.Windows.Forms.Timer { Interval=25000 };
        watchdog.Tick += delegate { form.Close(); };
        watchdog.Start();
        Application.Run(form);
    }
}
