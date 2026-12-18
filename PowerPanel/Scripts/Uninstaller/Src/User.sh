#!/usr/bin/env bash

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