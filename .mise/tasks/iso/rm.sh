#!/bin/bash
#
# Stop and remove the install VM, its NVRAM, its TPM state and its disk.
# The installer ISO in output/iso/ stays.
#
#MISE description="Remove the install VM and its disk"

set -euo pipefail

main() {
  if ! virsh dominfo "${ISO_VM_NAME}" >/dev/null 2>&1; then
    echo "The VM ${ISO_VM_NAME} does not exist."
    return 0
  fi
  if [[ "$(virsh domstate "${ISO_VM_NAME}")" != "shut off" ]]; then
    virsh destroy "${ISO_VM_NAME}" >/dev/null
  fi
  virsh undefine "${ISO_VM_NAME}" --nvram --tpm --storage vda
}

main "$@"
