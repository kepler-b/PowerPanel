#!/usr/bin/env bash
set -euo pipefail

SERVICE_NAME="powerpanel"
APP_USER="powerpanel"
APP_GROUP="powerpanel"

APP_DIR="/opt/powerpanel"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
SUDOERS_FILE="/etc/sudoers.d/${SERVICE_NAME}"
SUDOERS_TMP="/etc/sudoers.d/.${SERVICE_NAME}.tmp"
COMMAND_FILE="/usr/local/bin/powerpanel"

echo "================================"
echo -e "       \033[31mPower\033[34mPanel\033[0m Uninstaller"
echo "================================"

# Check administrator privileges

if [[ "$EUID" -eq 0 ]]; then
    echo "Do not run as root directly."
    echo "Use: bash delete.sh"
    exit 1
fi

echo
echo "Requesting administrator privileges..."

sudo -v

# 1. Stop application

echo
echo "[1/6] Stopping PowerPanel..."

sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true
echo "Service stopped."

# 2. Disable automatic startup

echo
echo "[2/6] Disabling automatic startup..."

sudo systemctl disable "$SERVICE_NAME" 2>/dev/null || true
echo "Automatic startup disabled."

# 3. Remove systemd service

echo
echo "[3/6] Removing systemd service..."

sudo rm -f "$SERVICE_FILE"
sudo systemctl daemon-reload
sudo systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true

echo "Systemd service removed."

# 4. Remove registered commands and permissions

echo
echo "[4/6] Removing commands and sudo permissions..."

sudo rm -f "$COMMAND_FILE" "$SUDOERS_FILE" "$SUDOERS_TMP"

echo "Commands and sudo permissions removed."

# 5. Remove application files

echo
echo "[5/6] Removing application files..."

if sudo test -d "$APP_DIR"; then
    sudo rm -rf -- "$APP_DIR"
    echo "Application directory removed."
else
    echo "Application directory not found."
fi

# 6. Remove system user and group

echo
echo "[6/6] Removing system user and group..."

if id "$APP_USER" >/dev/null 2>&1; then
    sudo userdel "$APP_USER"
    echo "User removed: $APP_USER"
else
    echo "User not found."
fi

if getent group "$APP_GROUP" >/dev/null; then
    if getent group "$APP_GROUP" | awk -F: '{ exit ($4 == "") }'; then
        sudo groupdel "$APP_GROUP"
        echo "Group removed: $APP_GROUP"
    else
        echo "Group retained: other users still belong to it."
    fi
else
    echo "Group not found."
fi

echo
echo "================================"
echo -e "       \033[31mPower\033[34mPanel\033[0m Removed"
echo "================================"
echo
echo "Application: removed"
echo "Service:     removed"
echo "User:        removed"
echo "Group:       removed or retained if in use"
echo "Sudoers:     removed"
echo "Command:     removed"
echo
echo "Source directory was preserved."
echo
echo "Uninstallation completed successfully."