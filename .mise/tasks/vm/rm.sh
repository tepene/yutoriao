#!/bin/bash
#
# Stop and remove the test VM and its disk.
#
#MISE description="Remove the test VM and its disk"

set -euo pipefail

main() {
  bcvk libvirt rm --force "${VM_NAME}"
}

main "$@"
