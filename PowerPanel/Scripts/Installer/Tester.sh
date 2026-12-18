#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/Src"

MODULES=(
    Header.sh
    Dependencies.sh
    Download.sh
    User.sh
    Sudoers.sh
    Systemd.sh
    Application.sh
    Finalize.sh
)

check_file() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        printf 'FAIL: File not found: %s\n' "$file" >&2
        return 1
    fi

    printf 'Checking %s ... ' "${file##*/}"

    if bash -n "$file"; then
        printf 'OK\n'
    else
        printf 'FAIL\n' >&2
        return 1
    fi
}

printf '%s\n' "PowerPanel Installer Tests"
printf '%s\n' "=========================="

for file in "${MODULES[@]}"; do
    check_file "$SRC_DIR/$file"
done

check_file "$SRC_DIR/Index.sh"
check_file "$ROOT_DIR/Builder.sh"


EXPECTED_SEQUENCE=(
    show_header
    check_dependencies
    download_release
    configure_user
    configure_sudoers
    configure_systemd
    install_application
    finalize_installation
)

ACTUAL_SEQUENCE="$(
    sed -n '/^show_header$/,$p' "$SRC_DIR/Index.sh" |
    grep -E '^[a-zA-Z_][a-zA-Z0-9_]*$' || true
)"

EXPECTED_TEXT="$(printf '%s\n' "${EXPECTED_SEQUENCE[@]}")"

if [[ "$ACTUAL_SEQUENCE" != "$EXPECTED_TEXT" ]]; then
    printf '%s\n' "FAIL: Installation sequence is incorrect." >&2
    exit 1
fi

printf '%s\n' "Checking installation sequence ... OK"

CONFIG_VARS=(
    APP_NAME
    SERVICE_NAME
    APP_USER
    APP_GROUP
    APP_DIR
    APP_BIN
    REPOSITORY
    RELEASE_URL
    SERVICE_FILE
    SUDOERS_FILE
    SUDOERS_TMP
)

for var in "${CONFIG_VARS[@]}"; do
    if ! grep -qE "^${var}=" "$SRC_DIR/Index.sh"; then
        printf 'FAIL: Configuration variable missing: %s\n' "$var" >&2
        exit 1
    fi
done

printf '%s\n' "Checking configuration variables ... OK"

printf '\n'
printf '%s\n' "All tests passed."