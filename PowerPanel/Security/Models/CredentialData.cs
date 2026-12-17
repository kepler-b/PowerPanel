namespace PowerPanel.Security.Models;

/// <summary>
/// Represents the persisted administrator authentication data.
/// </summary>
public class CredentialData
{
    /// <summary>
    /// Gets or sets the administrator login.
    /// </summary>
    public string Login { get; set; } = string.Empty;

    /// <summary>
    /// Gets or sets the hashed administrator password.
    /// </summary>
    public string PasswordHash { get; set; } = string.Empty;
}