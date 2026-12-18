#!/usr/bin/env bash
set -Eeuo pipefail

APP_NAME="PowerPanel"
SERVICE_NAME="powerpanel"
APP_USER="powerpanel"
APP_GROUP="powerpanel"

APP_DIR="/opt/powerpanel"
APP_BIN="PowerPanel"

REPOSITORY="kepler-b/PowerPanel"
RELEASE_URL="https://github.com/${REPOSITORY}/releases/latest"

SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
SUDOERS_FILE="/etc/sudoers.d/${SERVICE_NAME}"
SUDOERS_TMP="/etc/sudoers.d/.${SERVICE_NAME}.tmp"

show_header
check_dependencies
download_release
configure_user
configure_sudoers
configure_systemd
install_application
finalize_installation