using System.Reflection;
using PowerPanel.Security;

namespace PowerPanel.Handlers;

/// <summary>
/// Handles command-line interface commands for PowerPanel.
/// </summary>
internal static class CliCommandHandler
{
    private sealed record Command(
        string Name,
        string Description,
        Action<string[]> Execute);

    private static readonly Command[] Commands =
    [
        new("version", "Show application version.", _ => ShowVersion()),
        new("credentials reset", "Generate new credentials.", _ => ResetCredentials())
    ];

    /// <summary>
    /// Processes the specified command-line arguments.
    /// Displays help when no command or a help option is provided.
    /// </summary>
    /// <param name="args">Command-line arguments passed to the application.</param>
    public static void Handle(string[] args)
    {
        if (args.Length == 0 ||
            args is ["help"] or ["--help"] or ["-h"])
        {
            ShowHelp();
            return;
        }

        var command = Commands.FirstOrDefault(c =>
            string.Join(' ', args) == c.Name);

        if (command is null)
        {
            Console.Error.WriteLine("Unknown command.");
            ShowHelp();
            return;
        }

        try
        {
            command.Execute(args);
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error: {ex.Message}");
        }
    }

    /// <summary>
    /// Displays the application version and a list of available commands.
    /// </summary>
    private static void ShowHelp()
    {
        Console.WriteLine($"PowerPanel {GetVersion()}");
        Console.WriteLine();
        Console.WriteLine("Usage:");

        foreach (var command in Commands)
        {
            Console.WriteLine($"  powerpanel {command.Name,-22} {command.Description}");
        }

        Console.WriteLine("  powerpanel help              Show available commands.");
    }

    /// <summary>
    /// Displays the current application version.
    /// </summary>
    private static void ShowVersion()
    {
        Console.WriteLine($"PowerPanel {GetVersion()}");
    }

    /// <summary>
    /// Retrieves the application version from assembly metadata.
    /// </summary>
    /// <returns>The application version, or "Unknown" if unavailable.</returns>
    private static string GetVersion()
    {
        return Assembly.GetEntryAssembly()?
            .GetCustomAttribute<AssemblyInformationalVersionAttribute>()?
            .InformationalVersion ?? "Unknown";
    }

    /// <summary>
    /// Generates and saves new user credentials.
    /// Displays the generated login and password.
    /// </summary>
    private static void ResetCredentials()
    {
        var credentials = new CredentialManager();
        var generated = credentials.Generate();

        CredentialManager.Save(
            generated.Login,
            generated.PasswordHash);

        Console.WriteLine("New credentials generated.");
        Console.WriteLine($"Login:    {generated.Login}");
        Console.WriteLine($"Password: {generated.Password}");
    }
}