#!/usr/bin/env bash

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