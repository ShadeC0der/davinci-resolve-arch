#!/bin/bash
# Automated DaVinci Resolve installer for Arch Linux
# Usage: ./install-davinci-resolve.sh [path/to/DaVinci_Resolve_*.zip]
#
# If no argument is provided, the script looks for the ZIP in:
#   1. Current directory
#   2. ~/Downloads

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()    { echo -e "${GREEN}==>${NC} $*"; }
warning() { echo -e "${YELLOW}==> WARNING:${NC} $*"; }
error()   { echo -e "${RED}==> ERROR:${NC} $*"; exit 1; }

# ── 1. Locate the ZIP ───────────────────────────────────────────────────────

find_zip() {
    local zip=""
    if [[ $# -ge 1 && -f "$1" ]]; then
        zip="$1"
    else
        zip=$(find . ~/Downloads -maxdepth 1 -name "DaVinci_Resolve_*_Linux.zip" 2>/dev/null | sort -V | tail -1)
    fi
    echo "$zip"
}

ZIP=$(find_zip "$@")
[[ -z "$ZIP" ]] && error "No DaVinci Resolve ZIP found.\nDownload it from https://www.blackmagicdesign.com/support/family/davinci-resolve-and-fusion\nand place it in the current directory or ~/Downloads."

ZIP=$(realpath "$ZIP")
info "Using installer: $ZIP"

# ── 2. Detect version from filename ─────────────────────────────────────────

FILENAME=$(basename "$ZIP")
VERSION=$(echo "$FILENAME" | grep -oP '(?<=DaVinci_Resolve_)[\d.]+(?=_Linux\.zip)')
[[ -z "$VERSION" ]] && error "Could not detect version from filename: $FILENAME"
info "Detected version: $VERSION"

# ── 3. Install dependencies from the Arch Linux Archive ─────────────────────

install_archive_pkg() {
    local pkg_name="$1"
    local url="$2"
    if pacman -Qi "$pkg_name" &>/dev/null; then
        info "$pkg_name is already installed, skipping."
    else
        info "Installing $pkg_name from Arch Archive..."
        sudo pacman -U --noconfirm "$url"
    fi
}

info "Installing pre-built dependencies..."
# These packages are no longer available in the official Arch repos
# and must be pulled from the Arch Linux Archive to avoid compiling Qt5 from source
install_archive_pkg "qt5-webchannel" \
    "https://archive.archlinux.org/packages/q/qt5-webchannel/qt5-webchannel-5.15.9+kde+r3-1-x86_64.pkg.tar.zst"
install_archive_pkg "qt5-location" \
    "https://archive.archlinux.org/packages/q/qt5-location/qt5-location-5.15.18+kde+r7-2-x86_64.pkg.tar.zst"
install_archive_pkg "qt5-webengine" \
    "https://archive.archlinux.org/packages/q/qt5-webengine/qt5-webengine-5.15.9-3-x86_64.pkg.tar.zst"
install_archive_pkg "qt5-websockets" \
    "https://archive.archlinux.org/packages/q/qt5-websockets/qt5-websockets-5.15.18+kde+r2-1-x86_64.pkg.tar.zst"
install_archive_pkg "gtk2" \
    "https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst"
install_archive_pkg "libpng12" \
    "https://archive.archlinux.org/packages/l/libpng12/libpng12-1.2.59-2-x86_64.pkg.tar.zst"

# Remaining dependencies available in the official repos
# installed explicitly so makepkg does not try to resolve them via pacman
info "Installing dependencies from official repos..."
sudo pacman -S --needed --noconfirm \
    qt5-multimedia qt5-x11extras qt5-svg qt5-quickcontrols2 \
    ffmpeg4.4 python-numpy apr-util luajit \
    libc++ libc++abi libxcrypt-compat xmlsec \
    glu fuse2 gst-plugins-bad-libs \
    jdk-openjdk onetbb

# ── 4. Prepare build directory ───────────────────────────────────────────────

BUILD_DIR="$HOME/.cache/davinci-resolve-build"
info "Preparing build directory: $BUILD_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# Clone the PKGBUILD from AUR
git clone https://aur.archlinux.org/davinci-resolve.git "$BUILD_DIR"

# Patch pkgver to match the downloaded ZIP version
sed -i "s/^pkgver=.*/pkgver=${VERSION}/" "$BUILD_DIR/PKGBUILD"
info "PKGBUILD patched to version $VERSION"

# ── 5. Copy the ZIP to the build directory ───────────────────────────────────

cp "$ZIP" "$BUILD_DIR/DaVinci_Resolve_${VERSION}_Linux.zip"
info "ZIP copied to build directory"

# ── 6. Build and install ─────────────────────────────────────────────────────

info "Starting build and installation..."
cd "$BUILD_DIR"
makepkg -si --skipchecksums --skippgpcheck

info "DaVinci Resolve $VERSION installed successfully."
echo -e "\nRun: ${GREEN}davinci-resolve${NC}"
