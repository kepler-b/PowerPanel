using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using MudBlazor.Services;
using NLog;
using NLog.Config;
using NLog.Web;
using PowerPanel.Components;
using PowerPanel.Security;

namespace PowerPanel;

/// <summary>
/// Provides the application entry point, service configuration,
/// authentication setup, HTTP pipeline configuration, and CLI commands.
/// </summary>
internal sealed class Program
{
    /// <summary>
    /// Defines the authentication session timeout in minutes.
    /// </summary>
    private const int SessionTimeout = 5;
    
    /// <summary>
    /// Application entry point.
    /// Starts the CLI command handler when arguments are provided;
    /// otherwise, initializes and runs the web application.
    /// </summary>
    /// <param name="args">Command-line arguments.</param>
    public static async Task Main(string[] args)
    {
        if (args.Length > 0)
        {
            HandleCommand(args);
            return;
        }

        var logger = LogManager
            .Setup()
            .LoadConfigurationFromFile()
            .GetCurrentClassLogger();

        try
        {
            var builder = WebApplication.CreateBuilder(args);

            builder.Logging.ClearProviders();
            builder.Host.UseNLog();

            ConfigureServices(builder);

            ConfigureAuthentication(builder);

            var app = builder.Build();

            LogManager.Configuration?.Install(new InstallationContext());

            ConfigureApp(app);

            await app.RunAsync();
        }
        catch (Exception e)
        {
            logger.Fatal(e);
            throw;
        }
        finally
        {
            LogManager.Shutdown();
        }
    }

    /// <summary>
    /// Registers application services and configures the Kestrel web server.
    /// Configures HTTPS using the application-managed TLS certificate
    /// and registers Blazor Server and MudBlazor services.
    /// </summary>
    /// <param name="builder">The web application builder.</param>
    private static void ConfigureServices(WebApplicationBuilder builder)
    {
        const int port = 5454;

        builder.WebHost.ConfigureKestrel(options =>
        {
            options.ListenAnyIP(port, listen =>
            {
                listen.UseHttps(CertificateManager.GetOrCreate());
            });
        });

        builder.Services.AddRazorComponents()
            .AddInteractiveServerComponents();

        builder.Services.AddMudServices();
    }

    /// <summary>
    /// Configures cookie-based authentication and authorization.
    /// Registers the credential manager, applies cookie security settings,
    /// enforces authentication by default, and validates session lifetime.
    /// </summary>
    /// <param name="builder">The web application builder.</param>
    private static void ConfigureAuthentication(WebApplicationBuilder builder)
    {
        builder.Services.AddSingleton<CredentialManager>();

        builder.Services
            .AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
            .AddCookie(options =>
            {
                options.Cookie.Name = "__Host-PowerPanel";
                options.Cookie.HttpOnly = true;
                options.Cookie.SecurePolicy = CookieSecurePolicy.Always;
                options.Cookie.SameSite = SameSiteMode.Strict;
                options.Cookie.Path = "/";

                options.LoginPath = "/login";
                options.LogoutPath = "/logout";

                options.ExpireTimeSpan = TimeSpan.FromMinutes(SessionTimeout);
                options.SlidingExpiration = true;

                options.Events.OnSigningIn = context =>
                {
                    var identity = context.Principal?.Identity as ClaimsIdentity;

                    identity?.AddClaim(new Claim(
                        "powerpanel_auth_time",
                        DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString()));

                    return Task.CompletedTask;
                };

                options.Events.OnValidatePrincipal = async context =>
                {
                    var authTime = context.Principal?
                        .FindFirst("powerpanel_auth_time")?.Value;

                    if (!long.TryParse(authTime, out var timestamp) ||
                        DateTimeOffset.UtcNow -
                        DateTimeOffset.FromUnixTimeSeconds(timestamp) >=
                        TimeSpan.FromHours(SessionTimeout))
                    {
                        context.RejectPrincipal();

                        await context.HttpContext.SignOutAsync(
                            CookieAuthenticationDefaults.AuthenticationScheme);
                    }
                };
            });

        builder.Services.AddAuthorization(options =>
        {
            options.FallbackPolicy =
                new Microsoft.AspNetCore.Authorization.AuthorizationPolicyBuilder()
                    .RequireAuthenticatedUser()
                    .Build();
        });
    }

    /// <summary>
    /// Configures the HTTP request pipeline, middleware, Razor components,
    /// and authentication endpoints.
    /// </summary>
    /// <param name="app">The configured web application.</param>
    private static void ConfigureApp(WebApplication app)
    {
        if (!app.Environment.IsDevelopment())
        {
            app.UseExceptionHandler("/Error", createScopeForErrors: true);
            app.UseHsts();
        }

        app.UseForwardedHeaders();

        app.UseHttpsRedirection();

        app.UseStatusCodePagesWithReExecute(
            "/not-found",
            createScopeForStatusCodePages: true);

        app.UseStaticFiles();
        app.MapStaticAssets().AllowAnonymous();

        app.UseRouting();

        app.UseAuthentication();
        app.UseAuthorization();

        app.UseAntiforgery();

        app.MapRazorComponents<App>()
            .AddInteractiveServerRenderMode();

        // Handles user authentication and establishes an authentication cookie.
        app.MapPost("/auth/login", async (
                HttpContext context,
                CredentialManager credentials) =>
            {
                var form = await context.Request.ReadFormAsync();

                var login = form["login"].ToString();
                var password = form["password"].ToString();

                if (string.IsNullOrWhiteSpace(login) ||
                    string.IsNullOrEmpty(password) ||
                    !credentials.Verify(login, password))
                {
                    context.Response.Redirect("/login?error=1");
                    return;
                }

                var claims = new[]
                {
                    new Claim(ClaimTypes.NameIdentifier, login),
                    new Claim(ClaimTypes.Name, login)
                };

                var identity = new ClaimsIdentity(
                    claims,
                    CookieAuthenticationDefaults.AuthenticationScheme);

                var principal = new ClaimsPrincipal(identity);

                await context.SignInAsync(
                    CookieAuthenticationDefaults.AuthenticationScheme,
                    principal,
                    new AuthenticationProperties
                    {
                        IsPersistent = false,
                        AllowRefresh = true,
                        ExpiresUtc = DateTimeOffset.UtcNow.AddMinutes(SessionTimeout)
                    });

                context.Response.Redirect("/");
            })
            .AllowAnonymous();

        // Terminates the current authentication session and clears the authentication cookie.
        app.MapPost("/auth/logout", async (HttpContext context) =>
            {
                await context.SignOutAsync(
                    CookieAuthenticationDefaults.AuthenticationScheme);

                context.Response.Redirect("/login");
            })
            .AllowAnonymous();
    }

    /// <summary>
    /// Processes command-line operations.
    /// Supports credential management commands independently of the web server.
    /// </summary>
    /// <param name="args">Command-line arguments.</param>
    private static void HandleCommand(string[] args)
    {
        if (args.Length != 2 || args[0] != "credentials")
        {
            Console.WriteLine("Usage:");
            Console.WriteLine("  PowerPanel credentials reset");
            return;
        }

        try
        {
            var credentials = new CredentialManager();

            switch (args[1])
            {
                case "reset":
                {
                    var generated = credentials.Generate();

                    CredentialManager.Save(
                        generated.Login,
                        generated.PasswordHash);

                    Console.WriteLine("New credentials generated.");
                    Console.WriteLine($"Login:    {generated.Login}");
                    Console.WriteLine($"Password: {generated.Password}");
                    break;
                }

                default:
                    Console.WriteLine("Unknown command.");
                    break;
            }
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error: {ex.Message}");
        }
    }
}
