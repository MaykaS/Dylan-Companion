using System;

static class ProbeTests
{
    static void Main()
    {
        foreach (var title in new[] { "Zoom Meeting", "Meet - abc - Browser", "Meeting | Project | Microsoft Teams", "Call | Team | Microsoft Teams" })
            if (!QuietProbe.IsMeeting(title)) throw new Exception(title);
        foreach (var title in new[] { "", "Meeting notes", "Chat | Microsoft Teams", "Dylan Preview", "Zoom Workplace" })
            if (QuietProbe.IsMeeting(title)) throw new Exception(title);
        Console.WriteLine("PASS meeting title examples");
    }
}
