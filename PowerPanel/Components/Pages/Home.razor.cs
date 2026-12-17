using Microsoft.AspNetCore.Components;
using PowerPanel.Services;

namespace PowerPanel.Components.Pages;

public partial class Home : ComponentBase
{
    private bool _isBusy;
    private bool _isRebooting;

    /// <summary>
    /// Handles the system shutdown action.
    /// Updates the component state and initiates a system shutdown.
    /// </summary>
    private void OnPowerOff()
    {
        _isRebooting = false;
        _isBusy = true;
        PowerControlService.PowerOff();
    }

    /// <summary>
    /// Handles the system restart action.
    /// Updates the component state and initiates a system reboot.
    /// </summary>
    private void OnRestart()
    {
        _isRebooting = true;
        _isBusy = true;
        PowerControlService.Restart();
    }
}