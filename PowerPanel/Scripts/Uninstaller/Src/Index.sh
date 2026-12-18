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

show_header
check_privileges
stop_service
remove_service
remove_commands
remove_application
remove_user
finalize_uninstallation