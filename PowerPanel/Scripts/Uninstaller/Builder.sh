#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/Src"
DIST_DIR="$ROOT_DIR/Dist"
OUTPUT_FILE="$DIST_DIR/Uninstall.sh"

printf '%s\n' "Running tests..."

bash "$ROOT_DIR/Tester.sh"

printf '\n'
printf '%s\n' "All tests passed. Building Uninstaller..."

MODULES=(
    Header.sh
    Privileges.sh
    Service.sh
    Commands.sh
    Application.sh
    User.sh
    Finalize.sh
)

for file in "${MODULES[@]}" Index.sh; do
    if [[ ! -f "$SRC_DIR/$file" ]]; then
        printf 'Error: Source file not found: %s\n' "$SRC_DIR/$file" >&2
        exit 1
    fi
done

mkdir -p "$DIST_DIR"

TEMP_OUTPUT="$(mktemp "$DIST_DIR/.Uninstall.XXXXXX")"
trap 'rm -f -- "$TEMP_OUTPUT"' EXIT

{
    printf '%s\n' '#!/usr/bin/env bash'
    printf '\n'

    awk '
        NR == 1 && /^#!/ { next }
        /^show_header$/ { exit }
        { print }
    ' "$SRC_DIR/Index.sh"

    for file in "${MODULES[@]}"; do
        printf '\n'
        awk 'NR == 1 && /^#!/ { next } { print }' "$SRC_DIR/$file"
    done

    printf '\n'
    sed -n '/^show_header$/,$p' "$SRC_DIR/Index.sh"

} > "$TEMP_OUTPUT"

chmod 755 "$TEMP_OUTPUT"
mv "$TEMP_OUTPUT" "$OUTPUT_FILE"

printf '\n'
printf 'Build completed: %s\n' "$OUTPUT_FILE"