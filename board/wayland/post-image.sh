#!/bin/sh

set -e

BOARD_DIR=$(dirname "$0")
GENIMAGE_CFG="${BINARIES_DIR}/genimage.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"

# Extract UUID from rootfs
UUID=$(dumpe2fs "$BINARIES_DIR/rootfs.ext2" 2>/dev/null | sed -n 's/^Filesystem UUID: *\(.*\)/\1/p')

# Update GRUB configuration with UUID
sed -i "s/UUID_TMP/$UUID/g" "$BINARIES_DIR/efi-part/EFI/BOOT/grub.cfg"

# Generate genimage configuration with UUID
sed "s/UUID_TMP/$UUID/g" "$BOARD_DIR/genimage.cfg" > "$GENIMAGE_CFG"

# Clean up any previous genimage run
rm -rf "$GENIMAGE_TMP"

# Generate the disk image
support/scripts/genimage.sh -c "$GENIMAGE_CFG"

# Convert raw disk image to VMDK format for VMware
echo "Converting disk.img to VMware VMDK format..."
if [ -f "$BINARIES_DIR/disk.img" ]; then
    # Check if qemu-img is available
    if command -v qemu-img >/dev/null 2>&1; then
        qemu-img convert -f raw -O vmdk "$BINARIES_DIR/disk.img" "$BINARIES_DIR/wayland-system.vmdk"
        echo "VMDK image created: $BINARIES_DIR/wayland-system.vmdk"
    elif [ -x "$HOST_DIR/bin/qemu-img" ]; then
        "$HOST_DIR/bin/qemu-img" convert -f raw -O vmdk "$BINARIES_DIR/disk.img" "$BINARIES_DIR/wayland-system.vmdk"
        echo "VMDK image created: $BINARIES_DIR/wayland-system.vmdk"
    else
        echo "Warning: qemu-img not found. VMDK conversion skipped."
        echo "You can manually convert using: qemu-img convert -f raw -O vmdk disk.img wayland-system.vmdk"
    fi
    
    # Create VMware VMX configuration file
    cat > "$BINARIES_DIR/wayland-system.vmx" <<EOF
.encoding = "UTF-8"
config.version = "8"
virtualHW.version = "19"
displayName = "Buildroot Wayland System"
guestOS = "other5xlinux-64"
memsize = "2048"
numvcpus = "2"
cpuid.coresPerSocket = "2"
firmware = "efi"
uefi.secureBoot.enabled = "FALSE"
scsi0.present = "TRUE"
scsi0.virtualDev = "pvscsi"
scsi0:0.present = "TRUE"
scsi0:0.fileName = "wayland-system.vmdk"
ethernet0.present = "TRUE"
ethernet0.virtualDev = "vmxnet3"
ethernet0.connectionType = "nat"
ethernet0.addressType = "generated"
sound.present = "TRUE"
sound.virtualDev = "hdaudio"
svga.autodetect = "TRUE"
svga.vramSize = "134217728"
mks.enable3d = "TRUE"
tools.syncTime = "TRUE"
tools.upgrade.policy = "upgradeAtPowerCycle"
virtualHW.productCompatibility = "hosted"
EOF
    echo "VMX configuration created: $BINARIES_DIR/wayland-system.vmx"
else
    echo "Error: disk.img not found!"
    exit 1
fi

echo "Build complete!"
echo "To use in VMware Workstation:"
echo "1. Open VMware Workstation"
echo "2. File -> Open -> Select wayland-system.vmx"
echo "3. Power on the virtual machine"