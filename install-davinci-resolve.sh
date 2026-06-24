#!/bin/bash
# Instalador automatizado de DaVinci Resolve para Arch Linux
# Uso: ./install-davinci-resolve.sh [ruta/al/DaVinci_Resolve_*.zip]
#
# Si no se pasa argumento, busca el ZIP en:
#   1. Directorio actual
#   2. ~/Downloads

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()    { echo -e "${GREEN}==>${NC} $*"; }
warning() { echo -e "${YELLOW}==> ADVERTENCIA:${NC} $*"; }
error()   { echo -e "${RED}==> ERROR:${NC} $*"; exit 1; }

# ── 1. Localizar el ZIP ──────────────────────────────────────────────────────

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
[[ -z "$ZIP" ]] && error "No se encontró ningún ZIP de DaVinci Resolve.\nDescárgalo desde https://www.blackmagicdesign.com/support/family/davinci-resolve-and-fusion\ny colócalo en la carpeta actual o en ~/Downloads."

ZIP=$(realpath "$ZIP")
info "Usando instalador: $ZIP"

# ── 2. Detectar versión desde el nombre del archivo ─────────────────────────

FILENAME=$(basename "$ZIP")
VERSION=$(echo "$FILENAME" | grep -oP '(?<=DaVinci_Resolve_)[\d.]+(?=_Linux\.zip)')
[[ -z "$VERSION" ]] && error "No se pudo detectar la versión desde el nombre: $FILENAME"
info "Versión detectada: $VERSION"

# ── 3. Instalar dependencias desde Arch Linux Archive ────────────────────────

install_archive_pkg() {
    local pkg_name="$1"
    local url="$2"
    if pacman -Qi "$pkg_name" &>/dev/null; then
        info "$pkg_name ya está instalado, omitiendo."
    else
        info "Instalando $pkg_name desde Arch Archive..."
        sudo pacman -U --noconfirm "$url"
    fi
}

info "Instalando dependencias pre-compiladas..."
# Paquetes del Arch Archive (no disponibles en repos oficiales actuales)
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

# Paquetes de repos oficiales que makepkg no puede instalar por sí solo
info "Instalando dependencias desde repos oficiales..."
sudo pacman -S --needed --noconfirm \
    qt5-multimedia qt5-x11extras qt5-svg qt5-quickcontrols2 \
    ffmpeg4.4 python-numpy apr-util luajit \
    libc++ libc++abi libxcrypt-compat xmlsec \
    glu fuse2 gst-plugins-bad-libs \
    jdk-openjdk onetbb

# ── 4. Preparar directorio de compilación ───────────────────────────────────

BUILD_DIR="$HOME/.cache/davinci-resolve-build"
info "Preparando directorio de compilación: $BUILD_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# Clonar PKGBUILD desde AUR
git clone https://aur.archlinux.org/davinci-resolve.git "$BUILD_DIR"

# Parchear pkgver para que coincida con el ZIP descargado
sed -i "s/^pkgver=.*/pkgver=${VERSION}/" "$BUILD_DIR/PKGBUILD"
info "PKGBUILD actualizado a versión $VERSION"

# ── 5. Copiar el ZIP al directorio de compilación ───────────────────────────

cp "$ZIP" "$BUILD_DIR/DaVinci_Resolve_${VERSION}_Linux.zip"
info "ZIP copiado al directorio de compilación"

# ── 6. Compilar e instalar ───────────────────────────────────────────────────

info "Iniciando compilación e instalación..."
cd "$BUILD_DIR"
makepkg -si --skipchecksums --skippgpcheck

info "DaVinci Resolve $VERSION instalado correctamente."
echo -e "\nEjecuta: ${GREEN}davinci-resolve${NC}"
