namespace PowerPanel.Services;

/// <summary>
/// Provides system power control operations for the Linux host.
/// Executes privileged system commands through sudo.
/// </summary>
internal static class PowerControlService
{
    /// <summary>
    /// Initiates a graceful shutdown of the Linux host.
    /// Executes <c>systemctl poweroff</c> through sudo.
    /// </summary>
    public static void PowerOff()
    {
        var startInfo = new System.Diagnostics.ProcessStartInfo
        {
            FileName = "/usr/bin/sudo",
            UseShellExecute = false,
            CreateNoWindow = true
        };

        startInfo.ArgumentList.Add("/usr/bin/systemctl");
        startInfo.ArgumentList.Add("poweroff");

        using var process = System.Diagnostics.Process.Start(startInfo);
    }

    /// <summary>
    /// Initiates a system reboot of the Linux host.
    /// Executes <c>systemctl reboot</c> through sudo.
    /// </summary>
    public static void Restart()
    {
        var startInfo = new System.Diagnostics.ProcessStartInfo
        {
            FileName = "/usr/bin/sudo",
            UseShellExecute = false,
            CreateNoWindow = true
        };

        startInfo.ArgumentList.Add("/usr/bin/systemctl");
        startInfo.ArgumentList.Add("reboot");

        using var process = System.Diagnostics.Process.Start(startInfo);
    }
}