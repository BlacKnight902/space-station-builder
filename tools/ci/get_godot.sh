#!/usr/bin/env bash
# Downloads the pinned Godot build for this runner, verifies its SHA-512 against
# the official SHA512-SUMS.txt, and prints the path of the executable.
# Usage: GODOT_VERSION=4.7.2 tools/ci/get_godot.sh <linux-x86_64|linux-arm64|windows|macos> <dest-dir>
set -euo pipefail
VERSION="${GODOT_VERSION:-4.7.2}"
PLATFORM="$1"
DEST="$2"
# Git Bash on Windows: use a POSIX path.
if command -v cygpath >/dev/null 2>&1; then DEST="$(cygpath -u "$DEST")"; fi
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
case "$PLATFORM" in
  linux-x86_64) ZIP="Godot_v${VERSION}-stable_linux.x86_64.zip"; EXE="Godot_v${VERSION}-stable_linux.x86_64" ;;
  linux-arm64)  ZIP="Godot_v${VERSION}-stable_linux.arm64.zip";  EXE="Godot_v${VERSION}-stable_linux.arm64" ;;
  windows)      ZIP="Godot_v${VERSION}-stable_win64.exe.zip";    EXE="Godot_v${VERSION}-stable_win64_console.exe" ;;
  macos)        ZIP="Godot_v${VERSION}-stable_macos.universal.zip"; EXE="Godot.app/Contents/MacOS/Godot" ;;
  *) echo "unknown platform $PLATFORM" >&2; exit 2 ;;
esac
mkdir -p "$DEST"
curl -fsSL -o "$DEST/$ZIP" "$BASE/$ZIP"
curl -fsSL -o "$DEST/SHA512-SUMS.txt" "$BASE/SHA512-SUMS.txt"
WANT="$(grep " ${ZIP}\$" "$DEST/SHA512-SUMS.txt" | cut -d' ' -f1)"
if command -v sha512sum >/dev/null; then GOT="$(sha512sum "$DEST/$ZIP" | cut -d' ' -f1)"; else GOT="$(shasum -a 512 "$DEST/$ZIP" | cut -d' ' -f1)"; fi
if [ -z "$WANT" ] || [ "$WANT" != "$GOT" ]; then echo "SHA-512 mismatch for $ZIP" >&2; exit 1; fi
# Runner images change: use whichever extractor this one has.
if command -v unzip >/dev/null 2>&1; then
  (cd "$DEST" && unzip -q -o "$ZIP")
elif command -v 7z >/dev/null 2>&1; then
  (cd "$DEST" && 7z x -y "$ZIP" >/dev/null)
elif command -v bsdtar >/dev/null 2>&1; then
  (cd "$DEST" && bsdtar -xf "$ZIP")
else
  (cd "$DEST" && python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(".")' "$ZIP" 2>/dev/null || python -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(".")' "$ZIP")
fi
if [ ! -f "$DEST/$EXE" ]; then echo "Godot executable missing after extraction: $DEST/$EXE" >&2; exit 1; fi
chmod +x "$DEST/$EXE" 2>/dev/null || true
echo "$DEST/$EXE"
