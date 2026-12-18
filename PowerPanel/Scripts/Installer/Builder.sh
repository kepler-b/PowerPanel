
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/Src"
DIST_DIR="$ROOT_DIR/Dist"
OUTPUT="$DIST_DIR/Install.sh"

printf '%s\n' "Running tests..."

bash "$ROOT_DIR/Tester.sh"

printf '\n'
printf '%s\n' "All tests passed. Building Installer..."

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

for file in Index.sh "${MODULES[@]}"; do
    if [[ ! -f "$SRC_DIR/$file" ]]; then
        printf 'Error: Source file not found: %s\n' "$SRC_DIR/$file" >&2
        exit 1
    fi
done

if ! grep -qx 'show_header' "$SRC_DIR/Index.sh"; then
    printf '%s\n' "Error: Installation entry point not found in Index.sh." >&2
    exit 1
fi

mkdir -p "$DIST_DIR"

TEMP_OUTPUT="$(mktemp "$DIST_DIR/.Install.XXXXXX")"
trap 'rm -f -- "$TEMP_OUTPUT"' EXIT

{
    printf '%s\n' '#!/usr/bin/env bash'
    printf '\n'

    awk '
        NR == 1 && /^#!/ { next }
        /^# / { next }
        /^SCRIPT_DIR=/ { next }
        /^source "\$SCRIPT_DIR\// { next }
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

bash -n "$TEMP_OUTPUT"
chmod 755 "$TEMP_OUTPUT"
mv -f "$TEMP_OUTPUT" "$OUTPUT"

printf '\n'
printf 'Build completed: %s\n' "$OUTPUT"