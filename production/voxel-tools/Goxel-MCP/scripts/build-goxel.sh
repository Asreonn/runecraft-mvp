#!/bin/sh
# Build Goxel with the command bridge used by goxel-mcp for live editing.
#
# No global installs and no sudo: on macOS, missing build tools (SCons, CMake,
# GLFW) are installed locally in .tools/.
#
# Usage:
#   sh scripts/build-goxel.sh
#
# Environment variables:
#   GOXEL_SRC   existing Goxel source tree (default: ./goxel-src, cloned below)
#   GOXEL_REPO  repository to clone (default: the official Goxel repository)
#   GOXEL_REF   branch or tag to clone (default: master)
#
# Result: goxel-build/goxel
set -eu

PKG="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${GOXEL_SRC:-$PKG/goxel-src}"
REPO="${GOXEL_REPO:-https://github.com/guillaumechereau/goxel.git}"
REF="${GOXEL_REF:-master}"
TOOLS="$PKG/.tools"
BUILD="$PKG/goxel-build"
OS="$(uname -s)"
ARCH="$(uname -m)"

# 1. Sources ---------------------------------------------------------------
if [ ! -f "$SRC/SConstruct" ]; then
    echo "Cloning $REPO ($REF) into $SRC"
    git clone --depth 1 --branch "$REF" "$REPO" "$SRC"
fi

# Work on a copy, so that the source tree stays untouched.
mkdir -p "$BUILD"
rsync -a --delete --exclude .git --exclude '*.o' --exclude /goxel \
    --exclude .sconsign.dblite "$SRC/" "$BUILD/"

# Goxel versions that do not include the bridge yet get it from the patch.
if [ ! -f "$BUILD/src/mcp_bridge.c" ]; then
    echo "Applying bridge/goxel-mcp-bridge.patch"
    (cd "$BUILD" && patch -p1 --forward --quiet < "$PKG/bridge/goxel-mcp-bridge.patch")
fi

# 2. Build tools -----------------------------------------------------------
SCONS="$(command -v scons || true)"
need_local_glfw=0
if ! command -v pkg-config >/dev/null 2>&1 || ! pkg-config --exists glfw3; then
    need_local_glfw=1
fi

if [ "$OS" != "Darwin" ] && [ "$need_local_glfw" = 1 ]; then
    echo "Missing dependencies.  On Debian / Ubuntu, install them with:" >&2
    echo "  sudo apt install scons pkg-config libglfw3-dev libgtk-3-dev" >&2
    exit 1
fi

if [ -z "$SCONS" ] || [ "$need_local_glfw" = 1 ]; then
    mkdir -p "$TOOLS/src" "$TOOLS/bin"
    if [ ! -x "$TOOLS/venv/bin/scons" ]; then
        echo "Installing SCons and CMake in $TOOLS/venv"
        python3 -m venv "$TOOLS/venv"
        "$TOOLS/venv/bin/pip" install -q scons cmake
    fi
    SCONS="${SCONS:-$TOOLS/venv/bin/scons}"
fi

if [ "$need_local_glfw" = 1 ]; then
    if [ ! -f "$TOOLS/local/lib/libglfw3.a" ]; then
        echo "Building GLFW 3.4 in $TOOLS/local"
        [ -d "$TOOLS/src/glfw-3.4" ] || curl -sL \
            https://github.com/glfw/glfw/archive/refs/tags/3.4.tar.gz \
            | tar xz -C "$TOOLS/src"
        "$TOOLS/venv/bin/cmake" -S "$TOOLS/src/glfw-3.4" -B "$TOOLS/build/glfw" \
            -DCMAKE_BUILD_TYPE=Release -DGLFW_BUILD_EXAMPLES=OFF \
            -DGLFW_BUILD_TESTS=OFF -DGLFW_BUILD_DOCS=OFF \
            -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX="$TOOLS/local" \
            -DCMAKE_OSX_ARCHITECTURES="$ARCH"
        "$TOOLS/venv/bin/cmake" --build "$TOOLS/build/glfw" -j8
        "$TOOLS/venv/bin/cmake" --install "$TOOLS/build/glfw"
    fi
    # Minimal pkg-config replacement that only knows the local GLFW.
    cat > "$TOOLS/bin/pkg-config" <<'SHIM'
#!/bin/sh
P="$(cd "$(dirname "$0")/.." && pwd)/local"
out=""
for a in "$@"; do
    case "$a" in
    --cflags) out="$out -I$P/include" ;;
    --libs) out="$out -L$P/lib -lglfw3 -framework Cocoa -framework IOKit -framework CoreFoundation -framework QuartzCore" ;;
    --exists|--version|glfw3) ;;
    *) echo "pkg-config shim: unsupported '$a'" >&2; exit 1 ;;
    esac
done
echo $out
SHIM
    chmod +x "$TOOLS/bin/pkg-config"
    PATH="$TOOLS/bin:$PATH"
    export PATH
fi

# 3. Build -------------------------------------------------------------------
(cd "$BUILD" && "$SCONS" mode=release -j8)
echo "OK: $BUILD/goxel"
"$BUILD/goxel" --version
