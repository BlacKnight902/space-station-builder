#!/usr/bin/env bash
# Install only the pinned Linux and Windows x86_64 release templates needed by
# the first-playtest desktop presets. The archive and SHA-512 sums are official.
set -euo pipefail
VERSION="${GODOT_VERSION:-4.7.2}"
DEST="${GODOT_EXPORT_TEMPLATES_DIR:-$HOME/.local/share/godot/export_templates/${VERSION}.stable}"
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
TPZ="Godot_v${VERSION}-stable_export_templates.tpz"
TMP="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/ssb-godot-templates-${VERSION}"
mkdir -p "$DEST" "$TMP"

if [[ -s "$DEST/version.txt" && "$(tr -d '\r\n' < "$DEST/version.txt")" == "${VERSION}.stable" \
  && -s "$DEST/linux_release.x86_64" && -s "$DEST/windows_release_x86_64.exe" ]]; then
  chmod +x "$DEST/linux_release.x86_64"
  echo "Godot ${VERSION} Linux/Windows release templates already installed at $DEST"
  exit 0
fi

curl --fail --location --retry 3 --retry-delay 2 -o "$TMP/$TPZ" "$BASE/$TPZ"
curl --fail --location --retry 3 --retry-delay 2 -o "$TMP/SHA512-SUMS.txt" "$BASE/SHA512-SUMS.txt"
WANT="$(grep " ${TPZ}$" "$TMP/SHA512-SUMS.txt" | cut -d' ' -f1)"
if command -v sha512sum >/dev/null 2>&1; then
  GOT="$(sha512sum "$TMP/$TPZ" | cut -d' ' -f1)"
else
  GOT="$(shasum -a 512 "$TMP/$TPZ" | cut -d' ' -f1)"
fi
if [[ -z "$WANT" || "$WANT" != "$GOT" ]]; then
  echo "SHA-512 mismatch for $TPZ" >&2
  exit 1
fi

for FILE in version.txt linux_release.x86_64 windows_release_x86_64.exe; do
  unzip -p "$TMP/$TPZ" "templates/$FILE" > "$DEST/$FILE"
  [[ -s "$DEST/$FILE" ]] || { echo "Missing template: $FILE" >&2; exit 1; }
done
[[ "$(tr -d '\r\n' < "$DEST/version.txt")" == "${VERSION}.stable" ]] || {
  echo "Export template version does not match ${VERSION}.stable" >&2
  exit 1
}
chmod +x "$DEST/linux_release.x86_64"
rm -f "$TMP/$TPZ" "$TMP/SHA512-SUMS.txt"
echo "Installed verified Godot ${VERSION} Linux and Windows x86_64 release templates."
