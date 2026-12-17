using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.AspNetCore.Identity;
using PowerPanel.Security.Extensions;
using PowerPanel.Security.Models;

namespace PowerPanel.Security;

/// <summary>
/// Manages PowerPanel authentication credentials, including generation,
/// persistent storage, password verification, and pepper management.
/// </summary>
public class CredentialManager
{
    private readonly PasswordHasher<string> _passwordHasher = new();

    private const string CredentialsFile = "credentials.json";

    /// <summary>
    /// Gets the path to the file containing the application password pepper.
    /// The file is stored in the current user's configuration directory.
    /// </summary>
    private static readonly string PepperFile = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
        ".config",
        "powerpanel",
        "pepper.key");

    /// <summary>
    /// Generates a new administrator login and a cryptographically secure password.
    /// Combines the credentials with the application pepper and hashes the result.
    /// </summary>
    /// <returns>
    /// A tuple containing the generated login, plaintext password,
    /// and password hash.
    /// </returns>
    public (string Login, string Password, string PasswordHash) Generate()
    {
        var login = $"admin-{RandomNumberGenerator.GetInt32(100000, 1000000)}";
        var password = Convert.ToBase64String(
            RandomNumberGenerator.GetBytes(24));

        var passwordHash = _passwordHasher.HashPassword(
            login,
            CombineCredentials(login, password));

        return (login, password, passwordHash);
    }

    /// <summary>
    /// Saves the administrator login and password hash to the credentials file.
    /// </summary>
    /// <param name="login">The administrator login.</param>
    /// <param name="passwordHash">The hashed administrator password.</param>
    public static void Save(string login, string passwordHash)
    {
        var credentials = new CredentialData
        {
            Login = login,
            PasswordHash = passwordHash
        };

        var json = JsonSerializer.Serialize(
            credentials,
            new JsonSerializerOptions { WriteIndented = true });

        using var stream = new FileStream(
            CredentialsFile,
            new FileStreamOptions
            {
                Mode = FileMode.Create,
                Access = FileAccess.Write,
                Share = FileShare.None,
                Options = FileOptions.None,
                UnixCreateMode = UnixFileMode.UserRead | UnixFileMode.UserWrite
            });

        using var writer = new StreamWriter(stream);
        writer.Write(json);
    }
    
    /// <summary>
    /// Verifies the supplied login and password against the stored credentials.
    /// </summary>
    /// <param name="login">The login to verify.</param>
    /// <param name="password">The plaintext password to verify.</param>
    /// <returns>
    /// <see langword="true"/> if the credentials are valid;
    /// otherwise, <see langword="false"/>.
    /// </returns>
    public bool Verify(string login, string password)
    {
        var credentials = CredentialDataExtensions.LoadCredentials(CredentialsFile);

        if (credentials is null ||
            !string.Equals(credentials.Login, login, StringComparison.Ordinal))
            return false;

        var result = _passwordHasher.VerifyHashedPassword(
            login,
            credentials.PasswordHash,
            CombineCredentials(login, password));

        return result != PasswordVerificationResult.Failed;
    }

    /// <summary>
    /// Combines the login, password, and application pepper into a single value
    /// before password hashing or verification.
    /// </summary>
    /// <param name="login">The administrator login.</param>
    /// <param name="password">The plaintext password.</param>
    /// <returns>The combined credential value.</returns>
    private static string CombineCredentials(string login, string password)
    {
        return $"{login}#*:{password}=?|{LoadPepper()}";
    }

    /// <summary>
    /// Loads the application pepper from disk.
    /// Creates the configuration directory and generates a new cryptographically
    /// secure pepper if the file does not exist.
    /// </summary>
    /// <returns>The stored pepper value.</returns>
    private static string LoadPepper()
    {
        var directory = Path.GetDirectoryName(PepperFile)!;

        Directory.CreateDirectory(directory);
        File.SetUnixFileMode(
            directory,
            UnixFileMode.UserRead |
            UnixFileMode.UserWrite |
            UnixFileMode.UserExecute);

        if (!File.Exists(PepperFile))
        {
            var pepper = Convert.ToBase64String(
                RandomNumberGenerator.GetBytes(32));

            using var stream = new FileStream(
                PepperFile,
                new FileStreamOptions
                {
                    Mode = FileMode.CreateNew,
                    Access = FileAccess.Write,
                    Share = FileShare.None,
                    Options = FileOptions.None,
                    UnixCreateMode = UnixFileMode.UserRead | UnixFileMode.UserWrite
                });

            using var writer = new StreamWriter(stream);
            writer.Write(pepper);
        }

        File.SetUnixFileMode(
            PepperFile,
            UnixFileMode.UserRead | UnixFileMode.UserWrite);

        return File.ReadAllText(PepperFile).Trim();
    }
}
