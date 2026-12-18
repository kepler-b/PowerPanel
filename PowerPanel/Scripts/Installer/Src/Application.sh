#!/usr/bin/env bash

rollback_application() {
    printf '%s\n' "Rolling back application..."

    sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true

    if [[ "${APP_INSTALLED:-0}" -eq 1 ]]; then
        sudo rm -rf -- "$APP_DIR"
    fi

    if [[ "${HAD_PREVIOUS:-0}" -eq 1 ]] &&
       sudo test -d "$BACKUP_DIR"; then

        if sudo mv "$BACKUP_DIR" "$APP_DIR"; then
            sudo restorecon -RF "$APP_DIR" || true
            sudo systemctl daemon-reload || true
            sudo systemctl restart "$SERVICE_NAME" || true
            printf '%s\n' "Previous version restored."
        else
            printf '%s\n' "CRITICAL: Failed to restore previous version." >&2
        fi
    fi
}

install_application() {
    local install_dir="$TEMP_DIR/install"
    local file

    HAD_PREVIOUS=0
    APP_INSTALLED=0
    BACKUP_DIR="$TEMP_DIR/backup"

    printf '\n'
    printf '%s\n' "[5/7] Installing application..."

    mkdir -p "$install_dir"
    cp -a "$SOURCE_DIR/." "$install_dir/"

    # Preserve existing credentials and certificate
    for file in credentials.json certificate.pfx; do
        if sudo test -f "$APP_DIR/$file"; then
            sudo cp -a "$APP_DIR/$file" "$install_dir/$file"
        fi
    done

    sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true

    # Back up previous installation
    if sudo test -d "$APP_DIR"; then
        if ! sudo mv "$APP_DIR" "$BACKUP_DIR"; then
            printf '%s\n' "Error: Failed to back up previous installation." >&2
            sudo systemctl restart "$SERVICE_NAME" || true
            exit 1
        fi

        HAD_PREVIOUS=1
    fi

    # Install new application
    if ! sudo mv "$install_dir" "$APP_DIR"; then
        printf '%s\n' "Error: Failed to install application files." >&2
        rollback_application
        exit 1
    fi

    APP_INSTALLED=1

    # Configure ownership and permissions
    if ! {
        sudo chown -R "$APP_USER:$APP_GROUP" "$APP_DIR" &&
        sudo find "$APP_DIR" -type d -exec chmod 750 {} + &&
        sudo find "$APP_DIR" -type f -exec chmod 640 {} + &&
        sudo chmod 750 "$APP_DIR/$APP_BIN" &&
        for file in credentials.json certificate.pfx; do
            if sudo test -f "$APP_DIR/$file"; then
                sudo chmod 600 "$APP_DIR/$file" || exit 1
            fi
        done &&
        sudo restorecon -RF "$APP_DIR"
    }; then
        printf '%s\n' "Error: Failed to configure application permissions." >&2
        rollback_application
        exit 1
    fi

    printf '%s\n' "Application files installed."
}