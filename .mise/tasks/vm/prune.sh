#!/bin/bash
#
# Remove disk images and container images from older builds.
#
#MISE description="Remove unused base disks and old image builds"

set -euo pipefail

#######################################
# Remove the bcvk base disks that no VM uses, then the unnamed images from
# older podman builds. Named images, for example the current dev image, stay.
# Arguments:
#   None
#######################################
main() {
  echo "==> Unused bcvk base disks"
  bcvk libvirt base-disks prune

  echo "==> Unnamed podman images"
  podman image prune --force

  echo "==> Remaining base disks"
  bcvk libvirt base-disks list
}

main "$@"
