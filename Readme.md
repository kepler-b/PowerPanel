# PowerPanel

**PowerPanel** is a lightweight web-based application for remotely managing Linux system power operations.

Built with C# and Blazor, it provides a minimal web interface for securely shutting down or restarting a system.

## Features

- **Power management** — shut down or restart the host system.
- **Web interface** — clean and responsive UI built with MudBlazor.
- **Authentication** — protected access to power management operations.
- **Restricted privileges** — runs under a dedicated system user with limited `sudo` permissions.
- **HTTPS** — uses an application-managed TLS certificate.
- **Logging** — structured application logging with NLog.
- **System integration** — runs as a systemd service and starts automatically with the system.
- **Lightweight deployment** — self-contained .NET application; no separate .NET Runtime installation is required.

## Technology Stack

| Component | Technology |
|---|---|
| Language | C# |
| Framework | .NET 10 |
| Application model | Blazor Server |
| UI components | MudBlazor 9.3.0 |
| Logging | NLog |
| Web server | Kestrel |
| Service management | systemd |
| Target platform | Linux |

## Requirements

### Runtime environment

- Linux system with systemd.
- Supported CPU architecture: `linux-arm64` or `linux-x64`.
- HTTPS-capable network access to the application.

The application is published as a self-contained deployment, so installing the .NET Runtime separately is not necessary.

### Development environment

- .NET 10 SDK.
- An IDE with C# and .NET support (JetBrains Rider, Visual Studio, or Visual Studio Code).

## Tested Platforms

- **AlmaLinux 9.9** — ARM64 (aarch64).
- **Raspberry Pi 4** — tested with AlmaLinux 9.9 (ARM64).

## Installation

The repository includes scripts for installing and removing PowerPanel:

| Script                                          | Description |
|-------------------------------------------------|---|
| [`install.sh`](./PowerPanel/Scripts/install.sh) | Installs the application, configures the system user, permissions, systemd service, and required commands. |
| [`delete.sh`](./PowerPanel/Scripts/delete.sh)   | Removes the application, systemd service, system user, and associated configuration. |

## Usage

After installation, access the web interface using the configured host address and HTTPS port:

`https://<host-address>:5454`

The web interface provides two operations:

- **Power Off** — shuts down the system.
- **Restart** — restarts the system.

To create or reset login credentials, run:

```bash
powerpanel credentials reset
```

## Security

PowerPanel follows the principle of least privilege:

- Runs as a dedicated unprivileged Linux system user.
- Does not run the application process as root.
- Grants only the required system commands through `sudoers`.
- Protects access to the web interface with authentication.
- Stores application data and generated certificates in its installation directory.

## License

See the repository license for details.