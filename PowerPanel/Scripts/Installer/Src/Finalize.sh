#!/usr/bin/env bash

finalize_installation() {
    printf '\n'
    printf '%s\n' "[6/7] Starting PowerPanel..."

    if ! sudo systemctl daemon-reload ||
       ! sudo systemctl enable "$SERVICE_NAME" ||
       ! sudo systemctl restart "$SERVICE_NAME" ||
       ! sudo systemctl is-active --quiet "$SERVICE_NAME"; then

        printf '%s\n' "Error: PowerPanel failed to start." >&2
        sudo journalctl -u "$SERVICE_NAME" -n 30 --no-pager || true

        rollback_application
        exit 1
    fi

    printf '%s\n' "PowerPanel started successfully."

    printf '\n'
    printf '%s\n' "[7/7] Registering PowerPanel command..."

    cat > "$TEMP_DIR/powerpanel" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [[ "$#" -ne 2 || "$1" != "credentials" || "$2" != "reset" ]]; then
    printf '%s\n' "Usage: powerpanel credentials reset" >&2
    exit 1
fi

exec sudo -u powerpanel -- bash -c '
    cd /opt/powerpanel
    exec /opt/powerpanel/PowerPanel credentials reset
'
EOF

    if ! sudo install -o root -g root -m 755 \
        "$TEMP_DIR/powerpanel" /usr/local/bin/powerpanel; then

        printf '%s\n' "Error: Failed to register PowerPanel command." >&2
        rollback_application
        exit 1
    fi

    if [[ "$HAD_PREVIOUS" -eq 1 ]]; then
        if ! sudo rm -rf -- "$BACKUP_DIR"; then
            printf '%s\n' "Warning: Could not remove previous installation backup." >&2
        fi
    fi

    printf '\n'
    printf '%s\n' "================================"
    printf '       \033[31mPower\033[34mPanel\033[0m Installed\n'
    printf '%s\n' "================================"
    printf '\n'

    printf 'Version:      %s\n' "$VERSION"
    printf 'Architecture: %s\n' "$ARCH"
    printf 'Application:  %s\n' "$APP_DIR"
    printf 'Service:      %s\n' "$SERVICE_NAME"
    printf 'User:         %s\n' "$APP_USER"
    printf '%s\n' "Port:         5454"

    printf '\n'
    printf '%s\n' "You must reset your credentials using:"
    printf '%s\n' "  powerpanel credentials reset"

    printf '\n'
    printf '%s\n' "Service status:"
    sudo systemctl status "$SERVICE_NAME" --no-pager || true

    printf '\n'
    printf '%s\n' "Installation completed successfully."
}