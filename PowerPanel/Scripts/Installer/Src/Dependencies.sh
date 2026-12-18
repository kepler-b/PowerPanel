#!/usr/bin/env bash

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