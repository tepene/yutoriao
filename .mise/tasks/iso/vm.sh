#!/bin/bash
#
# Create the install VM, boot the installer ISO in it and open its console.
# The VM has UEFI with Secure Boot (Microsoft keys) and a TPM 2.0 (swtpm), so
# the disk unlock with TPM2 can be tested. It runs in the libvirt session of
# the current user, without root. An existing install VM is replaced.
#
# The disk is first in the boot order. While it is empty, the firmware boots
# the ISO. After the install, the VM boots from the disk.
#
# The network uses passt. Port ISO_VM_SSH_PORT on 127.0.0.1 of the host goes
# to port 22 in the VM, for mise run iso:ssh.
#
#MISE description="Create the install VM and boot the installer ISO"

set -euo pipefail

readonly ISO="output/iso/yutoriao-installer.iso"

#######################################
# Write an error message with a time stamp to stderr.
# Arguments:
#   The message.
#######################################
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

#######################################
# Remove the install VM, its NVRAM, its TPM state and its disk, if it exists.
# Globals:
#   ISO_VM_NAME
#######################################
remove_vm() {
  if virsh dominfo "${ISO_VM_NAME}" >/dev/null 2>&1; then
    if [[ "$(virsh domstate "${ISO_VM_NAME}")" != "shut off" ]]; then
      virsh destroy "${ISO_VM_NAME}" >/dev/null
    fi
    virsh undefine "${ISO_VM_NAME}" --nvram --tpm --storage vda >/dev/null
  fi
}

#######################################
# Create and start the VM. The 3D and SPICE settings are the same as in
# vm:start: niri does not start with a software renderer.
# Globals:
#   ISO_VM_NAME, ISO_VM_DISK_GIB, ISO_VM_SSH_PORT, VM_MEMORY, VM_CPUS
#######################################
create_vm() {
  local memory_mib
  memory_mib="$(($(numfmt --from=iec "${VM_MEMORY}") / 1024 / 1024))"
  virt-install \
    --name "${ISO_VM_NAME}" \
    --osinfo fedora-unknown \
    --memory "${memory_mib}" \
    --vcpus "${VM_CPUS}" \
    --machine q35 \
    --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=yes,firmware.feature1.name=enrolled-keys,firmware.feature1.enabled=yes \
    --tpm backend.type=emulator,backend.version=2.0,model=tpm-crb \
    --disk "size=${ISO_VM_DISK_GIB},format=qcow2,bus=virtio,boot.order=1" \
    --disk "path=$(realpath "${ISO}"),device=cdrom,readonly=on,boot.order=2" \
    --network "passt,portForward=127.0.0.1:${ISO_VM_SSH_PORT}:22" \
    --video model.type=virtio,model.heads=1,model.acceleration.accel3d=yes \
    --graphics spice,listen=none,gl.enable=yes \
    --import \
    --noautoconsole
}

main() {
  if [[ ! -e "${ISO}" ]]; then
    err "${ISO} not found. Build it first with: mise run iso:build"
    exit 1
  fi
  echo "==> Remove the old install VM ${ISO_VM_NAME}"
  remove_vm
  echo "==> Create the install VM ${ISO_VM_NAME}"
  create_vm
  echo "==> Open the console"
  virt-manager \
    --connect "${LIBVIRT_DEFAULT_URI}" \
    --show-domain-console "${ISO_VM_NAME}"
}

main "$@"
