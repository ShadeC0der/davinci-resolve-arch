# DaVinci Resolve — Arch Linux Installer

Script that automates the installation of DaVinci Resolve on Arch Linux, installing the required legacy dependencies from the Arch Linux Archive.

## Requirements

- Arch Linux with `yay` or `paru`
- Internet connection
- DaVinci Resolve ZIP installer (see step 1)

## Step 1 — Download the installer

Manually download the ZIP file from the official Blackmagic Design website:

> https://www.blackmagicdesign.com/support/family/davinci-resolve-and-fusion

Select **DaVinci Resolve for Linux** and download the `.zip` file.  
Place it in either of these locations:

- The same folder as the script (`davinci-resolve-arch/`)
- Your `~/Downloads` folder

## Step 2 — Run the script

```bash
./install-davinci-resolve.sh
```

Or pass the ZIP path directly:

```bash
./install-davinci-resolve.sh ~/Downloads/DaVinci_Resolve_21.0.1_Linux.zip
```

The script will ask for your `sudo` password once at the start.

## What the script does

1. Automatically finds the ZIP and extracts the version from the filename
2. Installs the following **pre-built packages from the Arch Linux Archive** (avoids compiling Qt5 from source, which takes hours and exhausts RAM):
   - `qt5-webchannel`
   - `qt5-location`
   - `qt5-webengine`
   - `qt5-websockets`
   - `gtk2`
   - `libpng12`
3. Installs the remaining dependencies from the official Arch repos
4. Clones the PKGBUILD from AUR and patches it to match the downloaded version
5. Builds and installs DaVinci Resolve with `makepkg`

## Why `yay -S davinci-resolve` is not enough

Some packages like `qt5-webengine` are no longer in the official Arch repos. Compiling them from AUR takes **over 3 hours** and can exhaust all available RAM. This script installs them from pre-built binaries in the Arch Linux Archive instead.

## Manual process (reference)

The following is the full process that the script automates, useful as a fallback or for troubleshooting.

### 1. Download the installer

From https://www.blackmagicdesign.com/support/family/davinci-resolve-and-fusion, download `DaVinci_Resolve_<version>_Linux.zip`.

### 2. Install dependencies from the Arch Linux Archive

```bash
sudo pacman -U https://archive.archlinux.org/packages/q/qt5-webchannel/qt5-webchannel-5.15.9+kde+r3-1-x86_64.pkg.tar.zst
sudo pacman -U https://archive.archlinux.org/packages/q/qt5-location/qt5-location-5.15.18+kde+r7-2-x86_64.pkg.tar.zst
sudo pacman -U https://archive.archlinux.org/packages/q/qt5-webengine/qt5-webengine-5.15.9-3-x86_64.pkg.tar.zst
sudo pacman -U https://archive.archlinux.org/packages/q/qt5-websockets/qt5-websockets-5.15.18+kde+r2-1-x86_64.pkg.tar.zst
sudo pacman -U https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst
sudo pacman -U https://archive.archlinux.org/packages/l/libpng12/libpng12-1.2.59-2-x86_64.pkg.tar.zst
```

### 3. Install dependencies from official repos

```bash
sudo pacman -S --needed \
    qt5-multimedia qt5-x11extras qt5-svg qt5-quickcontrols2 \
    ffmpeg4.4 python-numpy apr-util luajit \
    libc++ libc++abi libxcrypt-compat xmlsec \
    glu fuse2 gst-plugins-bad-libs \
    jdk-openjdk onetbb
```

### 4. Clone the PKGBUILD from AUR

```bash
git clone https://aur.archlinux.org/davinci-resolve.git
cd davinci-resolve
```

### 5. Patch the version in the PKGBUILD

The AUR PKGBUILD may have a different version than the downloaded ZIP. Edit the `pkgver` line to match:

```bash
# Example for version 21.0.1:
sed -i "s/^pkgver=.*/pkgver=21.0.1/" PKGBUILD
```

### 6. Copy the ZIP to the PKGBUILD folder

```bash
cp ~/Downloads/DaVinci_Resolve_21.0.1_Linux.zip ./DaVinci_Resolve_21.0.1_Linux.zip
```

### 7. Build and install

```bash
makepkg -si --skipchecksums --skippgpcheck
```

- `--skipchecksums`: skips checksum verification (needed because the ZIP version may not exactly match the original PKGBUILD)
- `--skippgpcheck`: skips PGP signature verification

---

## Uninstall

```bash
sudo pacman -Rns davinci-resolve
```

To also remove the installed dependencies:

```bash
sudo pacman -Rns qt5-webengine qt5-webchannel qt5-location qt5-websockets gtk2 libpng12
```
