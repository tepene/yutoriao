#!/bin/bash
#
# Split the local image into layers by package with chunkah. The result has
# the tag <tag>-chunked, for example localhost/yutoriao:dev-chunked.
# Test it in the VM with: IMAGE_TAG=dev-chunked mise run vm:start
#
#MISE description="Split the local image into layers by package (chunkah)"

set -euo pipefail

readonly SOURCE="localhost/${IMAGE_NAME}:${IMAGE_TAG}"
readonly TARGET="localhost/${IMAGE_NAME}:${IMAGE_TAG}-chunked"
readonly MAX_LAYERS=128

#######################################
# Write an error message with a time stamp to stderr.
# Arguments:
#   The message.
#######################################
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

#######################################
# Run chunkah on the source image and load the result into podman.
# The image config (labels, for example containers.bootc and the version) goes
# to chunkah as a file. --prune /sysroot/ and the removed ostree labels make
# the OSTree-based image a plain image, as the chunkah docs recommend.
# Globals:
#   SOURCE, TARGET, MAX_LAYERS, CHUNKAH_IMAGE
#######################################
rechunk() {
  local config_dir
  config_dir="$(mktemp -d)"
  # shellcheck disable=SC2064 # Expand config_dir now, not at exit.
  trap "rm -rf '${config_dir}'" EXIT

  podman inspect "${SOURCE}" >"${config_dir}/config.json"

  podman run --rm \
    --mount "type=image,src=${SOURCE},target=/chunkah" \
    --volume "${config_dir}:/run/src:ro,Z" \
    "${CHUNKAH_IMAGE}" \
    build \
    --config /run/src/config.json \
    --tag "${TARGET}" \
    --max-layers "${MAX_LAYERS}" \
    --prune /sysroot/ \
    --label ostree.commit- \
    --label ostree.final-diffid- \
    | podman load --quiet
}

#######################################
# Show the layer count and the labels that bootc needs.
# Globals:
#   SOURCE, TARGET
#######################################
show_result() {
  local image
  for image in "${SOURCE}" "${TARGET}"; do
    echo "${image}:"
    podman image inspect "${image}" --format \
      '  layers: {{len .RootFS.Layers}}
  containers.bootc: {{index .Labels "containers.bootc"}}
  version: {{index .Labels "org.opencontainers.image.version"}}'
  done
}

main() {
  if ! podman image exists "${SOURCE}"; then
    err "Image ${SOURCE} not found. Run 'mise run build' first."
    exit 1
  fi

  echo "==> Rechunk ${SOURCE} to ${TARGET}"
  rechunk

  echo "==> Result"
  show_result
}

main "$@"
