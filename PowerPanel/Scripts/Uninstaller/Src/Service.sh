#!/usr/bin/env bash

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