#!/bin/sh

set -e

BOARD_DIR=$(dirname "$0")

# Copy GRUB configuration
cp -f "$BOARD_DIR/grub.cfg" "$BINARIES_DIR/efi-part/EFI/BOOT/grub.cfg"

# Create necessary directories for Wayland
mkdir -p "$TARGET_DIR/run/user/1000"
mkdir -p "$TARGET_DIR/etc/xdg/weston"

# Copy Weston configuration if it exists
if [ -f "$BOARD_DIR/weston.ini" ]; then
    cp -f "$BOARD_DIR/weston.ini" "$TARGET_DIR/etc/xdg/weston/"
fi

# Set permissions for Wayland runtime directory
echo "d /run/user/1000 0700 1000 1000 -" >> "$TARGET_DIR/usr/lib/tmpfiles.d/wayland.conf"

# Enable getty on tty1
if [ -d "$TARGET_DIR/etc/systemd/system/getty.target.wants" ]; then
    ln -sf /lib/systemd/system/getty@.service \
        "$TARGET_DIR/etc/systemd/system/getty.target.wants/getty@tty1.service"
fi