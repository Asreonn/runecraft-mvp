#!/bin/sh
# macOS only: package the Goxel build (goxel-build/goxel) as a double-clickable
# application, "Goxel MCP.app", that starts Goxel with the command bridge
# enabled for a given workspace.
#
# Usage:
#   sh scripts/make-app.sh [WORKSPACE]
#
# WORKSPACE is the folder used by the MCP server (GOXEL_MCP_WORKSPACE); it
# defaults to the current directory.  The bridge socket is created in
# WORKSPACE/.goxel-mcp/goxel.sock, where the server looks for it.
set -eu

PKG="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$(cd "${1:-.}" && pwd)"
BIN="$PKG/goxel-build/goxel"
ICONS="$PKG/goxel-build/osx/goxel/goxel/Assets.xcassets/AppIcon.appiconset"
APP="${GOXEL_APP_OUT:-$PKG/Goxel MCP.app}"

[ "$(uname -s)" = Darwin ] || { echo "make-app.sh is for macOS only" >&2; exit 1; }
[ -x "$BIN" ] || { echo "Missing $BIN: run scripts/build-goxel.sh first" >&2; exit 1; }
VERSION="$("$BIN" --version | awk '{print $2}')"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/goxel"
printf '%s\n' "$WORKSPACE" > "$APP/Contents/Resources/workspace.txt"

cat > "$APP/Contents/MacOS/goxel-mcp-launcher" <<'EOF'
#!/bin/sh
# Start Goxel with the command bridge enabled.
HERE="$(cd "$(dirname "$0")" && pwd)"
WS="$(cat "$HERE/../Resources/workspace.txt")"
STATE="$WS/.goxel-mcp"
mkdir -p "$STATE"
export GOXEL_MCP_SOCKET="$STATE/goxel.sock"
exec "$HERE/goxel" "$@" >> "$STATE/goxel-live.log" 2>&1
EOF
chmod +x "$APP/Contents/MacOS/goxel-mcp-launcher"

if [ -d "$ICONS" ]; then
    SET="$(mktemp -d)/goxel.iconset"
    mkdir -p "$SET"
    for s in 16 32 128 256 512; do
        cp "$ICONS/$s.png" "$SET/icon_${s}x${s}.png"
        d=$((s * 2))
        [ -f "$ICONS/$d.png" ] && cp "$ICONS/$d.png" "$SET/icon_${s}x${s}@2x.png"
    done
    iconutil -c icns "$SET" -o "$APP/Contents/Resources/goxel.icns" || true
fi

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Goxel MCP</string>
  <key>CFBundleDisplayName</key><string>Goxel MCP</string>
  <key>CFBundleIdentifier</key><string>local.goxel-mcp.goxel</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleExecutable</key><string>goxel-mcp-launcher</string>
  <key>CFBundleIconFile</key><string>goxel</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
</dict>
</plist>
EOF

# Ad-hoc signature (local use only).
codesign --force --deep -s - "$APP" 2>/dev/null || true
echo "OK: $APP (Goxel $VERSION, workspace $WORKSPACE)"
