#!/usr/bin/env bash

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