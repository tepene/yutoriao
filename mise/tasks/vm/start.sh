#!/bin/bash
#
# Create the test VM from the local image and open its console.
# bcvk creates the VM in the libvirt session of the current user, without root.
# An existing VM with the same name is replaced.
#
#MISE description="Create and start the test VM from the local image"

set -euo pipefail

readonly IMAGE="localhost/${IMAGE_NAME}:${IMAGE_TAG}"
readonly SSH_RETRIES=60
readonly SSH_RETRY_SECONDS=5

#######################################
# Write an error message with a time stamp to stderr.
# Arguments:
#   The message.
#######################################
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

#######################################
# Create the VM with bcvk. bcvk starts the VM after it creates it.
# Kernel arguments, for this VM only:
#   systemd.wants=sshd.service: bcvk needs SSH, but the image keeps sshd
#     disabled.
#   systemd.gpt_auto=0: the bcvk disk has no /boot partition, so systemd
#     puts an automount on /boot. ostree cannot remount it, and updates and
#     switches get lost at the reboot.
# Globals:
#   IMAGE, VM_NAME, VM_DISK_SIZE, VM_MEMORY, VM_CPUS
#######################################
create_vm() {
  bcvk libvirt run \
    --name "${VM_NAME}" \
    --replace \
    --detach \
    --filesystem btrfs \
    --disk-size "${VM_DISK_SIZE}" \
    --memory "${VM_MEMORY}" \
    --cpus "${VM_CPUS}" \
    --graphical-console \
    --karg systemd.wants=sshd.service \
    --karg systemd.gpt_auto=0 \
    "${IMAGE}"
}

#######################################
# Stop the VM if it runs. A hard stop is safe before the first real boot.
# Globals:
#   VM_NAME
#######################################
stop_vm() {
  if [[ "$(virsh domstate "${VM_NAME}")" != "shut off" ]]; then
    virsh destroy "${VM_NAME}" >/dev/null
  fi
}

#######################################
# Give the VM a virtio GPU with 3D and a SPICE display with OpenGL.
# bcvk sets device='virtio-vga', which has no 3D. niri does not start with a
# software renderer. clearxml removes the bcvk setting.
# Globals:
#   VM_NAME
#######################################
enable_3d() {
  virt-xml "${VM_NAME}" --edit --video \
    clearxml=yes,model.type=virtio,model.heads=1,model.acceleration.accel3d=yes
  virt-xml "${VM_NAME}" --edit --graphics \
    type=spice,listen=none,gl.enable=yes
}

#######################################
# Wait until bcvk can connect to the VM with SSH.
# Globals:
#   VM_NAME, SSH_RETRIES, SSH_RETRY_SECONDS
# Returns:
#   0 if SSH works, 1 after the last try.
#######################################
wait_for_ssh() {
  local attempt
  for ((attempt = 1; attempt <= SSH_RETRIES; attempt++)); do
    if bcvk libvirt ssh --timeout 5 "${VM_NAME}" true >/dev/null 2>&1; then
      return 0
    fi
    sleep "${SSH_RETRY_SECONDS}"
  done
  err "SSH to ${VM_NAME} does not work" \
    "after $((SSH_RETRIES * SSH_RETRY_SECONDS)) seconds."
  return 1
}

#######################################
# Create the login user, then restart the greeter. The greeter reads the
# user list when it starts, and the user does not exist at boot.
# Globals:
#   VM_NAME, VM_USER, VM_PASSWORD
#######################################
create_user() {
  local remote_cmd
  printf -v remote_cmd \
    'useradd -m -G wheel %q && echo %q | chpasswd && systemctl restart greetd' \
    "${VM_USER}" "${VM_USER}:${VM_PASSWORD}"
  bcvk libvirt ssh "${VM_NAME}" "${remote_cmd}"
}

main() {
  if ! podman image exists "${IMAGE}"; then
    err "Image ${IMAGE} not found. Run 'mise run build' first."
    exit 1
  fi

  echo "==> Create ${VM_NAME} from ${IMAGE}"
  create_vm
  stop_vm

  echo "==> Enable 3D graphics"
  enable_3d

  echo "==> Start ${VM_NAME}"
  virsh start "${VM_NAME}"

  echo "==> Wait for SSH"
  wait_for_ssh

  echo "==> Create user ${VM_USER}"
  create_user

  mise run vm:view
}

main "$@"
