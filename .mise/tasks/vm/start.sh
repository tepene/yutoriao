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
# Time for the viewer to connect before the greeter starts for the new user.
readonly VIEWER_CONNECT_SECONDS=5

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
#   rhgb quiet: show the Plymouth boot graphic. The image has no kargs.d file
#     for them. Anaconda adds them at an ISO install, and a rebase keeps them
#     from the old system. bcvk does not use Anaconda, so add them here.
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
    --karg rhgb \
    --karg quiet \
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
# Print a property of systemd-localed on the host, without the D-Bus type.
# A list (the locale) comes out as words, divided by spaces.
# Arguments:
#   The property name, for example X11Layout.
# Outputs:
#   The value. Nothing if the value is empty.
#######################################
host_locale1() {
  busctl get-property org.freedesktop.locale1 /org/freedesktop/locale1 \
    org.freedesktop.locale1 "$1" \
    | sed -E 's/^(s|as [0-9]+) ?//; s/"//g'
}

#######################################
# Give the VM the keyboard layout and the locale of the host.
# The VM gets the keys as positions (scancodes) and uses its own layout.
# The niri config of the image has no xkb layout, so niri uses the layout
# from systemd-localed. VM_XKB_LAYOUT, if set, replaces the host layout.
# Globals:
#   VM_NAME, VM_XKB_LAYOUT
#######################################
set_keyboard_and_locale() {
  local remote_cmd keymap setting
  local -a locale

  if [[ -n "${VM_XKB_LAYOUT:-}" ]]; then
    # Without --no-convert, localed also sets a matching console keymap.
    printf -v remote_cmd 'localectl set-x11-keymap %q' "${VM_XKB_LAYOUT}"
  else
    keymap="$(host_locale1 VConsoleKeymap)"
    printf -v remote_cmd \
      'localectl set-x11-keymap --no-convert %q %q %q %q' \
      "$(host_locale1 X11Layout)" "$(host_locale1 X11Model)" \
      "$(host_locale1 X11Variant)" "$(host_locale1 X11Options)"
    if [[ -n "${keymap}" ]]; then
      printf -v remote_cmd '%s && localectl set-keymap --no-convert %q' \
        "${remote_cmd}" "${keymap}"
    fi
  fi

  # localed refuses a locale that the VM does not have. This is not an error
  # for the test VM, so only show a warning and continue.
  read -ra locale <<<"$(host_locale1 Locale)"
  if ((${#locale[@]} > 0)); then
    remote_cmd+=" && { localectl set-locale"
    for setting in "${locale[@]}"; do
      printf -v remote_cmd '%s %q' "${remote_cmd}" "${setting}"
    done
    remote_cmd+=" || echo 'Warning: the locale of the host is not set.' >&2; }"
  fi

  bcvk libvirt ssh "${VM_NAME}" "${remote_cmd}"
}

#######################################
# Create the login user, then start the greeter again. The greeter reads the
# user list when it starts, and the user does not exist at boot.
# A plain "systemctl restart greetd" can leave the old greeter session on the
# seat for some seconds. That session still holds the display, and the new
# greeter shows a black screen. So stop greetd, end all sessions of the greetd
# user, wait until they are gone (at most 10 seconds), then start greetd.
# Globals:
#   VM_NAME, VM_USER, VM_PASSWORD
#######################################
create_user() {
  local remote_cmd
  # shellcheck disable=SC2016 # $(seq 20) must expand in the VM, not here
  printf -v remote_cmd \
    'useradd -m -G wheel %q && echo %q | chpasswd && systemctl stop greetd && { loginctl terminate-user greetd || true; } && for _ in $(seq 20); do loginctl list-sessions --no-legend | grep -qw greetd || break; sleep 0.5; done && systemctl start greetd' \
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

  # Before create_user, because the greeter restart there uses the layout.
  echo "==> Set the keyboard layout and the locale"
  set_keyboard_and_locale

  # Open the viewer before the greeter starts for the new user. With SPICE and
  # 3D graphics, a viewer that connects later shows a black screen until the
  # guest draws a new frame. The greeter draws no new frame while it waits.
  # virt-manager can stay in the foreground, so start it in the background.
  # It keeps running after this script ends.
  echo "==> Open the console"
  mise run vm:view >/dev/null 2>&1 &
  disown
  sleep "${VIEWER_CONNECT_SECONDS}"

  echo "==> Create user ${VM_USER}"
  create_user
  echo "If the screen stays black, run: mise run vm:ssh 'systemctl restart greetd'"
}

main "$@"
