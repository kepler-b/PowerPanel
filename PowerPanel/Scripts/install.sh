#!/usr/bin/env bash
set -euo pipefail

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

echo "================================"
echo -e "       \033[31mPower\033[34mPanel\033[0m Installer"
echo "================================"

# 1. Detect architecture

case "$(uname -m)" in
    aarch64)
        ARCH="arm64"
        ;;
    x86_64)
        ARCH="amd64"
        ;;
    *)
        echo "Error: Unsupported architecture: $(uname -m)"
        exit 1
        ;;
esac

for CMD in curl tar sha256sum awk; do
    if ! command -v "$CMD" >/dev/null 2>&1; then
        echo "Error: Required command not found: $CMD"
        exit 1
    fi
done

TEMP_DIR="$(mktemp -d)"
trap 'sudo rm -rf "$TEMP_DIR"' EXIT

# 2. Download and verify release

echo
echo "[1/7] Downloading PowerPanel..."

LATEST_URL="$(curl -fsSL -o /dev/null -w '%{url_effective}' "$RELEASE_URL")"
VERSION="${LATEST_URL##*/}"

if [[ ! "$VERSION" =~ ^v[0-9]+(\.[0-9]+)*$ ]]; then
    echo "Error: Could not determine latest release version."
    exit 1
fi

ARCHIVE_NAME="PowerPanel_linux_${ARCH}_${VERSION}.tar.gz"
RELEASE_BASE_URL="https://github.com/${REPOSITORY}/releases/download/${VERSION}"

SOURCE_DIR="$TEMP_DIR/publish"
ARCHIVE_PATH="$TEMP_DIR/$ARCHIVE_NAME"

echo "Version: $VERSION"
echo "Architecture: $ARCH"

curl -fL --retry 3 \
    "$RELEASE_BASE_URL/$ARCHIVE_NAME" \
    -o "$ARCHIVE_PATH"

curl -fL --retry 3 \
    "$RELEASE_BASE_URL/SHA256SUMS" \
    -o "$TEMP_DIR/SHA256SUMS"

CHECKSUM_LINE="$(awk -v file="$ARCHIVE_NAME" '$2 == file { print; found=1 } END { if (!found) exit 1 }' "$TEMP_DIR/SHA256SUMS")"

echo "Verifying SHA-256..."

(
    cd "$TEMP_DIR"
    printf '%s\n' "$CHECKSUM_LINE" | sha256sum -c -
)

echo "Extracting application..."

mkdir -p "$SOURCE_DIR"
tar -xzf "$ARCHIVE_PATH" -C "$SOURCE_DIR"

if [[ ! -f "$SOURCE_DIR/$APP_BIN" ]]; then
    echo "Error: $APP_BIN not found in release archive."
    exit 1
fi

echo "Release successfully downloaded and verified."

# 3. Configure system user

echo
echo "[2/7] Configuring system user..."

if ! getent group "$APP_GROUP" >/dev/null; then
    sudo groupadd --system "$APP_GROUP"
    echo "Created group: $APP_GROUP"
else
    echo "Group already exists."
fi

if id "$APP_USER" >/dev/null 2>&1; then
    sudo usermod \
        --gid "$APP_GROUP" \
        --home "$APP_DIR" \
        --shell /sbin/nologin \
        "$APP_USER"

    echo "Updated user: $APP_USER"
else
    sudo useradd \
        --system \
        --gid "$APP_GROUP" \
        --home-dir "$APP_DIR" \
        --no-create-home \
        --shell /sbin/nologin \
        "$APP_USER"

    echo "Created user: $APP_USER"
fi

# 4. Configure sudo permissions

echo
echo "[3/7] Configuring sudo permissions..."

sudo tee "$SUDOERS_TMP" >/dev/null <<EOF
$APP_USER ALL=(root) NOPASSWD: /usr/bin/systemctl poweroff, /usr/bin/systemctl reboot
EOF

if ! sudo visudo -c -f "$SUDOERS_TMP"; then
    sudo rm -f "$SUDOERS_TMP"
    echo "Error: Invalid sudoers configuration."
    exit 1
fi

sudo install -o root -g root -m 440 "$SUDOERS_TMP" "$SUDOERS_FILE"
sudo rm -f "$SUDOERS_TMP"

echo "Allowed commands:"
echo "  systemctl poweroff"
echo "  systemctl reboot"

# 5. Configure systemd

echo
echo "[4/7] Creating systemd service..."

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

echo "Systemd service configured."



# 6. Install application

echo
echo "[5/7] Installing application..."

INSTALL_DIR="$TEMP_DIR/install"
BACKUP_DIR="$TEMP_DIR/backup"

mkdir -p "$INSTALL_DIR"
cp -a "$SOURCE_DIR/." "$INSTALL_DIR/"

for FILE in credentials.json certificate.pfx; do
    if sudo test -f "$APP_DIR/$FILE"; then
        sudo cp -a "$APP_DIR/$FILE" "$INSTALL_DIR/$FILE"
    fi
done

for FILE in credentials.json certificate.pfx; do
    if sudo test -f "$INSTALL_DIR/$FILE"; then
        sudo chmod 600 "$INSTALL_DIR/$FILE"
    fi
done

sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true

HAD_PREVIOUS=0

if sudo test -d "$APP_DIR"; then
    if ! sudo mv "$APP_DIR" "$BACKUP_DIR"; then
        echo "Error: Failed to back up previous installation."
        exit 1
    fi
    HAD_PREVIOUS=1
fi

if ! sudo mv "$INSTALL_DIR" "$APP_DIR"; then
    echo "Error: Failed to install application files."

    if [[ "$HAD_PREVIOUS" -eq 1 ]]; then
        sudo mv "$BACKUP_DIR" "$APP_DIR"
        sudo restorecon -RF "$APP_DIR"
        sudo systemctl restart "$SERVICE_NAME" || true
        echo "Previous version restored."
    fi

    exit 1
fi

sudo chown -R "$APP_USER:$APP_GROUP" "$APP_DIR"

sudo find "$APP_DIR" -type d -exec chmod 750 {} +
sudo find "$APP_DIR" -type f -exec chmod 640 {} +
sudo chmod 750 "$APP_DIR/$APP_BIN"

for FILE in credentials.json certificate.pfx; do
    if sudo test -f "$APP_DIR/$FILE"; then
        sudo chmod 600 "$APP_DIR/$FILE"
    fi
done

sudo restorecon -RF "$APP_DIR"

echo "Application files installed."

# 7. Start application and register command

echo
echo "[6/7] Starting PowerPanel..."

if ! sudo systemctl daemon-reload ||
   ! sudo systemctl enable "$SERVICE_NAME" ||
   ! sudo systemctl restart "$SERVICE_NAME" ||
   ! sudo systemctl is-active --quiet "$SERVICE_NAME"; then

    echo "Error: PowerPanel failed to start."
    sudo journalctl -u "$SERVICE_NAME" -n 30 --no-pager

    sudo systemctl stop "$SERVICE_NAME" 2>/dev/null || true
    sudo rm -rf -- "$APP_DIR"

    if [[ "$HAD_PREVIOUS" -eq 1 ]]; then
        sudo mv "$BACKUP_DIR" "$APP_DIR"
        sudo restorecon -RF "$APP_DIR"
        sudo systemctl daemon-reload
        sudo systemctl restart "$SERVICE_NAME" || true
        echo "Previous version restored."
    fi

    exit 1
fi

echo "PowerPanel started successfully."

if [[ "$HAD_PREVIOUS" -eq 1 ]]; then
    sudo rm -rf -- "$BACKUP_DIR"
fi

echo
echo "[7/7] Registering PowerPanel command..."

sudo tee /usr/local/bin/powerpanel >/dev/null <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [[ "$#" -ne 2 || "$1" != "credentials" || "$2" != "reset" ]]; then
    echo "Usage: powerpanel credentials reset"
    exit 1
fi

exec sudo -u powerpanel -- bash -c '
    cd /opt/powerpanel
    exec /opt/powerpanel/PowerPanel credentials reset
'
EOF

sudo chmod 755 /usr/local/bin/powerpanel
sudo chown root:root /usr/local/bin/powerpanel

echo
echo "================================"
echo -e "       \033[31mPower\033[34mPanel\033[0m Installed"
echo "================================"
echo
echo "Version:      $VERSION"
echo "Architecture: $ARCH"
echo "Application:  $APP_DIR"
echo "Service:      $SERVICE_NAME"
echo "User:         $APP_USER"
echo "Port:         5454"
echo
echo "You must reset your credentials using:"
echo "  powerpanel credentials reset"
echo
echo "Service status:"
sudo systemctl status "$SERVICE_NAME" --no-pager

echo
echo "Installation completed successfully."