#!/usr/bin/env bash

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