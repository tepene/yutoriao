#!/bin/bash
#
# Open the console of the test VM in virt-manager.
#
#MISE description="Open the test VM console in virt-manager"

set -euo pipefail

main() {
  virt-manager \
    --connect "${LIBVIRT_DEFAULT_URI}" \
    --show-domain-console "${VM_NAME}"
}

main "$@"
