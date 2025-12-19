#!/bin/bash

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Elan 04f3:0c8e Libfprint Fix Installer ===${NC}"

# 1. HARDWARE CHECK
TARGET_ID="04f3:0c8e"
if ! lsusb -d "$TARGET_ID" &> /dev/null; then
    echo -e "${RED}ERROR: Elan device $TARGET_ID not found!${NC}"
    echo "This patch is specific to this hardware. Aborting."
    exit 1
fi

# 2. DEPENDENCIES (Arch Linux specific)
if command -v pacman &> /dev/null; then
    echo "Installing build dependencies..."
    sudo pacman -S --needed base-devel meson ninja libusb glib2 systemd git python-gobject libfprint fprintd
else
    echo -e "${RED}Warning: Not on Arch Linux. Please ensure build dependencies (meson, ninja, libusb, glib2, libfprint) are installed.${NC}"
    echo "Press ENTER to continue anyway, or Ctrl+C to abort."
    read
fi

# 3. PREPARE BUILD
WORK_DIR="/tmp/elan_driver_build"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

echo "Cloning libfprint..."
git clone https://gitlab.freedesktop.org/libfprint/libfprint.git
cd libfprint

# 4. APPLY PATCHES
echo "Applying patches..."
REPO_ROOT=$(dirname $(readlink -f "$0"))
SRC_DIR="$REPO_ROOT/src"

if [ ! -f "$SRC_DIR/elanmoc2.c" ]; then
    # Fallback if script is run directly from the folder
    SRC_DIR="../../src"
fi

cp "$REPO_ROOT/src/elanmoc2.c" libfprint/drivers/elanmoc2/
cp "$REPO_ROOT/src/elanmoc2.h" libfprint/drivers/elanmoc2/

# 5. COMPILE
echo "Compiling..."
meson setup build
meson compile -C build

# 6. INSTALL
echo "Installing..."
if [ -f "build/libfprint/libfprint-2.so.2.0.0" ]; then
    sudo cp build/libfprint/libfprint-2.so.2.0.0 /usr/lib/
    # Backup original link just in case
    # sudo ln -sf /usr/lib/libfprint-2.so.2.0.0 /usr/lib/libfprint-2.so.2
else
    echo -e "${RED}Compilation failed! File libfprint-2.so.2.0.0 not found.${NC}"
    exit 1
fi

echo "Restarting fprintd..."
sudo systemctl restart fprintd

# 7. PAM CONFIG
echo "Configuring PAM (/etc/pam.d/system-auth)..."
PAM_FILE="/etc/pam.d/system-auth"
if [ -f "$PAM_FILE" ]; then
    if ! grep -q "pam_fprintd.so" "$PAM_FILE"; then
        echo "Adding pam_fprintd.so to $PAM_FILE"
        sudo cp "$PAM_FILE" "${PAM_FILE}.bak"
        sudo sed -i '/auth       required                    pam_faillock.so      preauth/a auth       sufficient                  pam_fprintd.so' "$PAM_FILE"
    else
        echo "PAM already configured."
    fi
else
    echo "Warning: $PAM_FILE not found. Please configure PAM manually."
fi

echo -e "${GREEN}=== SUCCESS! ===${NC}"
echo "You can now enroll your fingerprint with: fprintd-enroll"
echo "Note: The first enrolled finger (index 0) will be used for verification."
