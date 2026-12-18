#!/usr/bin/env bash

remove_commands() {
    printf '\n'
    printf '%s\n' "[3/6] Removing commands and sudo permissions..."

    sudo rm -f "$COMMAND_FILE" "$SUDOERS_FILE" "$SUDOERS_TMP"

    printf '%s\n' "Commands and sudo permissions removed."
}