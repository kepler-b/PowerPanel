using System.Text.Json;
using PowerPanel.Security.Models;

namespace PowerPanel.Security.Extensions;

/// <summary>
/// Provides extension methods for loading and handling credential data.
/// </summary>
internal static class CredentialDataExtensions
{
    /// <summary>
    /// Loads stored authentication credentials from the specified file.
    /// </summary>
    /// <param name="filePath">The path to the credentials file.</param>
    /// <returns>
    /// The deserialized credential data, or <see langword="null"/>
    /// if the file does not exist.
    /// </returns>
    public static CredentialData? LoadCredentials(string filePath)
    {
        if (!File.Exists(filePath))
            return null;

        var json = File.ReadAllText(filePath);

        return JsonSerializer.Deserialize<CredentialData>(json);
    }
}