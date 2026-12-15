#!/bin/bash
#
# Remove local build output.
#
#MISE description="Remove local build output"

set -euo pipefail

main() {
  rm -rf output
}

main "$@"
