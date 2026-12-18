#!/usr/bin/env bash

configure_user() {
    printf '\n'
    printf '%s\n' "[2/7] Configuring system user..."

    if ! getent group "$APP_GROUP" >/dev/null; then
        sudo groupadd --system "$APP_GROUP"
        printf 'Created group: %s\n' "$APP_GROUP"
    else
        printf '%s\n' "Group already exists."
    fi

    if id "$APP_USER" >/dev/null 2>&1; then
        sudo usermod \
            --gid "$APP_GROUP" \
            --home "$APP_DIR" \
            --shell /sbin/nologin \
            "$APP_USER"

        printf 'Updated user: %s\n' "$APP_USER"
    else
        sudo useradd \
            --system \
            --gid "$APP_GROUP" \
            --home-dir "$APP_DIR" \
            --no-create-home \
            --shell /sbin/nologin \
            "$APP_USER"

        printf 'Created user: %s\n' "$APP_USER"
    fi
}