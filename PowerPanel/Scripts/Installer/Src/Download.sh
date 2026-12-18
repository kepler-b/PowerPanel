#!/usr/bin/env bash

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