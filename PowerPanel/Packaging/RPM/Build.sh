#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
REPOSITORY_DIR="$(cd -- "$PROJECT_DIR/.." && pwd)"

APP_NAME="powerpanel"
SPEC_FILE="$SCRIPT_DIR/powerpanel.spec"
SOURCE_DIR="$HOME/rpmbuild/SOURCES"
OUTPUT_DIR="$PROJECT_DIR/Packaging/rpm"

usage() {
    printf '%s\n' \
        "Usage: Build.sh <architecture> <version>" \
        "Architecture: arm64 | amd64" \
        "Example: Build.sh arm64 1.0.0"
}

if [[ "$#" -ne 2 ]]; then
    usage >&2
    exit 1
fi

ARCH="$1"
VERSION="${2#v}"

case "$ARCH" in
    arm64)
        RPM_ARCH="aarch64"
        ;;
    amd64)
        RPM_ARCH="x86_64"
        ;;
    *)
        printf 'Error: Unsupported architecture: %s\n' "$ARCH" >&2
        usage >&2
        exit 1
        ;;
esac

if [[ ! "$VERSION" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
    printf 'Error: Invalid version: %s\n' "$VERSION" >&2
    exit 1
fi

for file in \
    "$SPEC_FILE" \
    "$SCRIPT_DIR/powerpanel" \
    "$SCRIPT_DIR/powerpanel.service" \
    "$SCRIPT_DIR/powerpanel.sudoers" \
    "$SCRIPT_DIR/powerpanel.path"
do
    if [[ ! -f "$file" ]]; then
        printf 'Error: Required file not found: %s\n' "$file" >&2
        exit 1
    fi
done

if ! command -v rpmbuild >/dev/null 2>&1; then
    printf '%s\n' "Error: rpmbuild is not installed." >&2
    exit 1
fi

PUBLISH_DIR="${PUBLISH_DIR:-}"

if [[ -z "$PUBLISH_DIR" || ! -d "$PUBLISH_DIR" ]]; then
    printf '%s\n' "Error: Set PUBLISH_DIR to the dotnet publish output directory." >&2
    exit 1
fi

if [[ ! -x "$PUBLISH_DIR/PowerPanel" ]]; then
    printf '%s\n' "Error: Published PowerPanel executable not found." >&2
    exit 1
fi

printf '\nPreparing RPM sources...\n'

mkdir -p "$SOURCE_DIR" "$OUTPUT_DIR"
rm -f "$OUTPUT_DIR"/*.rpm

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

mkdir -p "$TEMP_DIR/publish"
cp -a "$PUBLISH_DIR/." "$TEMP_DIR/publish/"

rm -f \
    "$TEMP_DIR/publish/appsettings.Development.json" \
    "$TEMP_DIR/publish/dotnet-tools.json" \
    "$TEMP_DIR/publish/PowerPanel.pdb"

cp "$SCRIPT_DIR/powerpanel" "$TEMP_DIR/"
cp "$SCRIPT_DIR/powerpanel.service" "$TEMP_DIR/"
cp "$SCRIPT_DIR/powerpanel.sudoers" "$TEMP_DIR/"
cp "$SCRIPT_DIR/powerpanel.path" "$TEMP_DIR/"

rm -rf "$SOURCE_DIR/publish"
mkdir -p "$SOURCE_DIR/publish"
cp -a "$TEMP_DIR/publish/." "$SOURCE_DIR/publish/"

cp "$TEMP_DIR/powerpanel" "$SOURCE_DIR/"
cp "$TEMP_DIR/powerpanel.service" "$SOURCE_DIR/"
cp "$TEMP_DIR/powerpanel.sudoers" "$SOURCE_DIR/"
cp "$TEMP_DIR/powerpanel.path" "$SOURCE_DIR/"

cp "$SPEC_FILE" "$TEMP_DIR/powerpanel.spec"

sed -i.bak \
    -e "s/^Version:.*/Version:        $VERSION/" \
    "$TEMP_DIR/powerpanel.spec"

rm -f "$TEMP_DIR/powerpanel.spec.bak"

printf 'Building %s RPM for %s...\n' "$APP_NAME" "$RPM_ARCH"

rpmbuild \
    --target "$RPM_ARCH" \
    --define "_topdir $HOME/rpmbuild" \
    --define "_rpmdir $TEMP_DIR/RPMS" \
    -bb "$TEMP_DIR/powerpanel.spec"

mkdir -p "$OUTPUT_DIR"

find "$TEMP_DIR/RPMS" -type f -name '*.rpm' \
    -exec cp {} "$OUTPUT_DIR/" \;

printf '\nRPM build completed.\n'
printf 'Output directory: %s\n' "$OUTPUT_DIR"

find "$OUTPUT_DIR" -maxdepth 1 -type f -name '*.rpm' -print