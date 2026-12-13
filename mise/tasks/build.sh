#!/bin/bash
#
# Build the YutoriAo container image with podman.
#
#MISE description="Build the container image with podman"

set -euo pipefail

#######################################
# Build the image from the Containerfile. If the working tree is clean, add
# the short git SHA to the image.
# Globals:
#   IMAGE_NAME
#   IMAGE_TAG
# Arguments:
#   None
#######################################
main() {
  local -a build_args=()
  if [[ -z "$(git status --porcelain)" ]]; then
    build_args+=(--build-arg "SHA_HEAD_SHORT=$(git rev-parse --short HEAD)")
  fi

  podman build \
    "${build_args[@]}" \
    --pull=newer \
    --tag "localhost/${IMAGE_NAME}:${IMAGE_TAG}" \
    .
}

main "$@"
