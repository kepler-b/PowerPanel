#!/usr/bin/env bash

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