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



show_header() {
    echo "================================"
    echo -e "       \033[31mPower\033[34mPanel\033[0m Installer"
    echo "================================"
}


check_dependencies() {
    case "$(uname -m)" in
        aarch64)
            ARCH="arm64"
            ;;
        x86_64)
            ARCH="amd64"
            ;;
        *)
            printf 'Error: Unsupported architecture: %s\n' "$(uname -m)" >&2
            exit 1
            ;;
    esac

    for CMD in curl tar sha256sum awk; do
        if ! command -v "$CMD" >/dev/null 2>&1; then
            printf 'Error: Required command not found: %s\n' "$CMD" >&2
            exit 1
        fi
    done

    TEMP_DIR="$(mktemp -d)"
    trap 'rm -rf -- "$TEMP_DIR"' EXIT
}


download_release() {
    local release_base_url
    local latest_url
    local archive_name
    local archive_path
    local checksum_line

    printf '\n'
    printf '%s\n' "[1/7] Downloading PowerPanel..."

    latest_url="$(curl -fsSL -o /dev/null -w '%{url_effective}' "$RELEASE_URL")"
    VERSION="${latest_url##*/}"

    if [[ ! "$VERSION" =~ ^v[0-9]+(\.[0-9]+)*$ ]]; then
        printf '%s\n' "Error: Could not determine latest release version." >&2
        exit 1
    fi

    archive_name="${APP_NAME}_linux_${ARCH}_${VERSION}.tar.gz"
    release_base_url="https://github.com/${REPOSITORY}/releases/download/${VERSION}"

    SOURCE_DIR="$TEMP_DIR/publish"
    archive_path="$TEMP_DIR/$archive_name"

    printf 'Version: %s\n' "$VERSION"
    printf 'Architecture: %s\n' "$ARCH"

    curl -fL --retry 3 \
        "$release_base_url/$archive_name" \
        -o "$archive_path"

    curl -fL --retry 3 \
        "$release_base_url/SHA256SUMS" \
        -o "$TEMP_DIR/SHA256SUMS"

    checksum_line="$(awk -v file="$archive_name" \
        '$2 == file { print; found=1 } END { if (!found) exit 1 }' \
        "$TEMP_DIR/SHA256SUMS")"

    printf '%s\n' "Verifying SHA-256..."

    (
        cd "$TEMP_DIR"
        printf '%s\n' "$checksum_line" | sha256sum -c -
    )

    printf '%s\n' "Extracting application..."

    mkdir -p "$SOURCE_DIR"
    tar -xzf "$archive_path" -C "$SOURCE_DIR"

    if [[ ! -f "$SOURCE_DIR/$APP_BIN" ]]; then
        printf 'Error: %s not found in release archive.\n' "$APP_BIN" >&2
        exit 1
    fi

    printf '%s\n' "Release successfully downloaded and verified."
}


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


configure_sudoers() {
    printf '\n'
    printf '%s\n' "[3/7] Configuring sudo permissions..."

    sudo tee "$SUDOERS_TMP" >/dev/null <<EOF
$APP_USER ALL=(root) NOPASSWD: /usr/bin/systemctl poweroff, /usr/bin/systemctl reboot
EOF

    if ! sudo visudo -c -f "$SUDOERS_TMP"; then
        sudo rm -f "$SUDOERS_TMP"
        printf '%s\n' "Error: Invalid sudoers configuration." >&2
        exit 1
    fi

    sudo install -o root -g root -m 440 "$SUDOERS_TMP" "$SUDOERS_FILE"
    sudo rm -f "$SUDOERS_TMP"

    printf '%s\n' "Allowed commands:"
    printf '%s\n' "  systemctl poweroff"
    printf '%s\n' "  systemctl reboot"
}


configure_systemd() {
    printf '\n'
    printf '%s\n' "[4/7] Creating systemd service..."

    sudo tee "$SERVICE_FILE" >/dev/null <<EOF
[Unit]
Description=$APP_NAME
After=network.target

[Service]
Type=simple
User=$APP_USER
Group=$APP_GROUP
WorkingDirectory=$APP_DIR
ExecStart=$APP_DIR/$APP_BIN
Restart=on-failure
RestartSec=5
Environment=ASPNETCORE_ENVIRONMENT=Production

[Install]
WantedBy=multi-user.target
EOF

    printf '%s\n' "Systemd service configured."
}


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

show_header
check_dependencies
download_release
configure_user
configure_sudoers
configure_systemd
install_application
finalize_installation