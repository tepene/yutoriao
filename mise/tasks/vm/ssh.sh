#!/bin/bash
#
# Connect to the test VM as root with SSH. bcvk keeps the SSH key in the VM
# definition. Extra arguments run as a command in the VM, for example:
#   mise run vm:ssh 'journalctl -b -u greetd'
#
#MISE description="Connect to the test VM as root with SSH"

set -euo pipefail

main() {
  exec bcvk libvirt ssh "${VM_NAME}" "$@"
}

main "$@"
