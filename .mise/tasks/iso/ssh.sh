#!/bin/bash
#
# Connect to the install VM with SSH, as the user that you made in the
# installer. Extra arguments run as a command in the VM, for example:
#   mise run iso:ssh 'systemctl --failed'
#
# The installed system does not start sshd, because the kickstart is the same
# for real installs. Run "sudo systemctl enable --now sshd" in the VM once.
#
# Each install makes a new host key, so this task does not save or check the
# host key. Use it only for the local install VM.
#
#MISE description="Connect to the install VM with SSH"

set -euo pipefail

#######################################
# Write an error message with a time stamp to stderr.
# Arguments:
#   The message.
#######################################
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

main() {
  local rc=0
  ssh \
    -p "${ISO_VM_SSH_PORT}" \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    -o LogLevel=ERROR \
    "${ISO_VM_USER}@127.0.0.1" "$@" || rc=$?
  if [[ "${rc}" -eq 255 ]]; then
    err "No SSH connection to ${ISO_VM_USER}@127.0.0.1:${ISO_VM_SSH_PORT}. Make sure that:"
    err "  - The VM runs and sshd is on: sudo systemctl enable --now sshd (in the VM console)."
    err "  - The VM was made by mise run iso:vm after the port forward was added."
    err "  - ISO_VM_USER is the user from the installer, for example: ISO_VM_USER=name mise run iso:ssh"
  fi
  exit "${rc}"
}

main "$@"
