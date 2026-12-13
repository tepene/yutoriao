#!/bin/bash
#
# Build the image, create and start the test VM, then remove the disk images
# and container images of older builds.
#
#MISE description="Build the image, start the test VM, remove old builds"

set -euo pipefail

main() {
  mise run build
  mise run vm:start
  mise run vm:prune
}

main "$@"
