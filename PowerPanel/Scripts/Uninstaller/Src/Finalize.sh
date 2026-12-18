#!/usr/bin/env bash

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