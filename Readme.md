# PowerPanel

**PowerPanel** is a lightweight web-based application for remotely managing Linux system power operations.

Built with C# and Blazor, it provides a minimal web interface for securely shutting down or restarting a system.

## Table of Contents

- [Features](#features)
- [Screenshots](#screenshots)
    - [Login](#login)
    - [Power Management](#power-management)
- [Technology Stack](#technology-stack)
- [Requirements](#requirements)
    - [Runtime Environment](#runtime-environment)
    - [Development Environment](#development-environment)
- [Tested Platforms](#tested-platforms)
- [Installation](#installation)
    - [Install](#install)
    - [Uninstall](#uninstall)
- [CLI Commands](#cli-commands)
- [Usage](#usage)
    - [Initial Setup](#initial-setup)
    - [Accessing the Web Interface](#accessing-the-web-interface)
- [Configuration and Data Storage](#configuration-and-data-storage)
- [Security](#security)
- [License](#license)

## Features

## Features

- **Power management** — shut down or restart the host system.
- **Web interface** — clean and responsive UI built with MudBlazor.
- **Authentication** — protected access to power management operations.
- **Restricted privileges** — runs under a dedicated system user with limited `sudo` permissions.
- **HTTPS** — uses an application-managed TLS certificate.
- **Logging** — structured application logging with NLog.
- **System integration** — runs as a systemd service and starts automatically with the system.
- **Lightweight deployment** — self-contained .NET application; no separate .NET Runtime installation is required.
- **Web interface** — clean, responsive UI built with MudBlazor, optimized for both desktop and mobile screen sizes.

## Screenshots

### Login
The authentication page provides protected access to the PowerPanel interface.
<p align="center">
  <img src="./Docs/Images/Login.png" alt="PowerPanel Login" width="300">
</p>

### Power Management
The main interface provides direct access to system power operations.
<p align="center">
  <img src="./Docs/Images/Panel.png" alt="PowerPanel Panel" width="300">
</p>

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

### Runtime Environment

- Linux system with systemd.
- Supported CPU architectures: `linux-arm64` and `linux-x64`.
- HTTPS-capable network access to the application.

The application is published as a self-contained deployment, so installing the .NET Runtime separately is not required.

### Development Environment

- .NET 10 SDK.
- An IDE with C# and .NET support, such as JetBrains Rider, Visual Studio, or Visual Studio Code.

## Tested Platforms

- **AlmaLinux 9.9** — ARM64 (aarch64).
- **Raspberry Pi 4** — tested with AlmaLinux 9.9 (ARM64).


## Installation

PowerPanel includes installation and removal scripts that can be executed directly from GitHub.

| Script | Description |
|---|---|
| [`Install.sh`](./PowerPanel/Scripts/Installer/Dist/Install.sh) | Installs PowerPanel and configures the system user, permissions, systemd service, and required commands. |
| [`Uninstall.sh`](./PowerPanel/Scripts/Uninstaller/Dist/Uninstall.sh) | Removes PowerPanel, its systemd service, system user, and associated configuration. |

### Install

To install PowerPanel, run:

```bash
curl -fsSL https://raw.githubusercontent.com/kepler-b/PowerPanel/refs/heads/main/PowerPanel/Scripts/Installer/Dist/Install.sh | bash
```

### Uninstall

To remove PowerPanel, run:

```bash
curl -fsSL https://raw.githubusercontent.com/kepler-b/PowerPanel/refs/heads/main/PowerPanel/Scripts/Uninstaller/Dist/Uninstall.sh | bash
```

Both commands download and execute the scripts directly from the `main` branch.

## CLI Commands

PowerPanel provides a command-line interface for managing application credentials and checking application information.

| Command | Description |
|---|---|
| `powerpanel` | Display available commands. |
| `powerpanel help` | Display available commands. |
| `powerpanel --help` | Display available commands. |
| `powerpanel -h` | Display available commands. |
| `powerpanel version` | Display application version. |
| `powerpanel -v` | Display application version. |
| `powerpanel credentials reset` | Generate and save new login credentials. |

## Usage

### Initial Setup

After installation, generate your login credentials:

```bash
powerpanel credentials reset
```

The command generates a login and password required to access the web interface. Save these credentials securely.

To reset your credentials later, run the same command again.

### Accessing the Web Interface

Open the following address in your browser:

```text
https://<host-address>:5454
```

Log in using the generated credentials.

The web interface provides two operations:

- **Power Off** — shuts down the system.
- **Restart** — restarts the system.

## Configuration and Data Storage

PowerPanel stores its application data and security-related files in its installation directory:

- **Credentials** — stored locally in a protected credentials file.
- **TLS certificate** — stored as a PKCS#12 (`.pfx`) certificate file.
- **Application data** — stored under `/opt/powerpanel`.

Access to these files is restricted to the dedicated `powerpanel` system user.

## Security

PowerPanel follows the principle of least privilege:

- Runs as a dedicated unprivileged Linux system user.
- Does not run the application process as root.
- Grants only the required system commands through `sudoers`.
- Protects access to the web interface with authentication.
- Stores application data and generated certificates in its installation directory.

## License

See the repository license for details.