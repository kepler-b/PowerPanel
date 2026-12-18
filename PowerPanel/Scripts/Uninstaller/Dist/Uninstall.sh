#!/usr/bin/env bash

set -Eeuo pipefail

SERVICE_NAME="powerpanel"
APP_USER="powerpanel"
APP_GROUP="powerpanel"

APP_DIR="/opt/powerpanel"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
SUDOERS_FILE="/etc/sudoers.d/${SERVICE_NAME}"
SUDOERS_TMP="/etc/sudoers.d/.${SERVICE_NAME}.tmp"
COMMAND_FILE="/usr/local/bin/powerpanel"



show_header() {
    echo "================================"
    echo -e "       \033[31mPower\033[34mPanel\033[0m Uninstaller"
    echo "================================"
}


check_privileges() {
    if [[ "$EUID" -eq 0 ]]; then
        printf '%s\n' "Do not run as root directly."
        printf '%s\n' "Use: bash uninstall.sh"
        exit 1
    fi

    printf '\n'
    printf '%s\n' "Requesting administrator privileges..."

    sudo -v
}


stop_service() {
    printf '\n'
    printf '%s\n' "[1/6] Stopping PowerPanel..."

    sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true

    printf '%s\n' "Service stopped."
}

remove_service() {
    printf '\n'
    printf '%s\n' "[2/6] Removing systemd service..."

    sudo systemctl disable "$SERVICE_NAME" 2>/dev/null || true
    sudo rm -f "$SERVICE_FILE"
    sudo systemctl daemon-reload
    sudo systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true

    printf '%s\n' "Systemd service removed."
}


remove_commands() {
    printf '\n'
    printf '%s\n' "[3/6] Removing commands and sudo permissions..."

    sudo rm -f "$COMMAND_FILE" "$SUDOERS_FILE" "$SUDOERS_TMP"

    printf '%s\n' "Commands and sudo permissions removed."
}


remove_application() {
    printf '\n'
    printf '%s\n' "[4/6] Removing application files..."

    if sudo test -d "$APP_DIR"; then
        sudo rm -rf -- "$APP_DIR"
        printf '%s\n' "Application directory removed."
    else
        printf '%s\n' "Application directory not found."
    fi
}


remove_user() {
    printf '\n'
    printf '%s\n' "[5/6] Removing system user and group..."

    if id "$APP_USER" >/dev/null 2>&1; then
        sudo userdel "$APP_USER"
        printf 'User removed: %s\n' "$APP_USER"
    else
        printf '%s\n' "User not found."
    fi

    if getent group "$APP_GROUP" >/dev/null; then
        if sudo groupdel "$APP_GROUP"; then
            printf 'Group removed: %s\n' "$APP_GROUP"
        else
            printf 'Group retained: other users still belong to it.\n'
        fi
    else
        printf '%s\n' "Group not found."
    fi
}


finalize_uninstallation() {
    printf '\n'
    printf '%s\n' "[6/6] Finalizing uninstallation..."

    printf '\n'
    printf '%s\n' "================================"
    printf '       \033[31mPower\033[34mPanel\033[0m Removed\n'
    printf '%s\n' "================================"
    printf '\n'

    printf '%s\n' "Application: removed"
    printf '%s\n' "Service:     removed"
    printf '%s\n' "User:        removed or not found"
    printf '%s\n' "Group:       removed or retained if in use"
    printf '%s\n' "Sudoers:     removed"
    printf '%s\n' "Command:     removed"

    printf '\n'
    printf '%s\n' "Source directory was preserved."

    printf '\n'
    printf '%s\n' "Uninstallation completed successfully."
}

show_header
check_privileges
stop_service
remove_service
remove_commands
remove_application
remove_user
finalize_uninstallation