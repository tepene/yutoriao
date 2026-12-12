#!/usr/bin/env bash

###############################################################################
# Image identity
###############################################################################
# Write the YutoriAo identity into /usr/share/ublue-os/image-info.json and
# /usr/lib/os-release. Without this step, tools report the base image
# (base-main) instead of YutoriAo.
# Adapted from https://github.com/projectbluefin/finpilot (build/00-image-info.sh)
###############################################################################

set -euo pipefail

: "${IMAGE_NAME:?IMAGE_NAME must be set}"
: "${IMAGE_VENDOR:?IMAGE_VENDOR must be set}"
: "${UBLUE_IMAGE_TAG:?UBLUE_IMAGE_TAG must be set}"
: "${BASE_IMAGE_NAME:?BASE_IMAGE_NAME must be set}"

VERSION="${VERSION:-${UBLUE_IMAGE_TAG}}"
HOME_URL="https://github.com/${IMAGE_VENDOR}/${IMAGE_NAME}"
DOCUMENTATION_URL="${HOME_URL}/blob/main/README.md"
SUPPORT_URL="${HOME_URL}/issues"
BUG_REPORT_URL="${SUPPORT_URL}/new"

IMAGE_INFO="/usr/share/ublue-os/image-info.json"
OS_RELEASE="/usr/lib/os-release"

FEDORA_MAJOR_VERSION="$(rpm -E %fedora)"

# The image is not verified against a signature policy yet.
# TODO: Change to ostree-image-signed when policy.json contains the cosign key.
IMAGE_REF="ostree-unverified-image:docker://ghcr.io/${IMAGE_VENDOR}/${IMAGE_NAME}"

json_escape() {
  local value=$1
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/\\n}
  value=${value//$'\r'/\\r}
  value=${value//$'\t'/\\t}
  printf '%s' "${value}"
}

set_os_release_value() {
  local key=$1
  local value=$2
  local escaped_value

  if grep -q "^${key}=" "${OS_RELEASE}"; then
    escaped_value=${value//\\/\\\\}
    escaped_value=${escaped_value//\"/\\\"}
    escaped_value=${escaped_value//&/\\&}
    escaped_value=${escaped_value//|/\\|}
    sed -i "s|^${key}=.*|${key}=\"${escaped_value}\"|" "${OS_RELEASE}"
  else
    printf '%s="%s"\n' "${key}" "${value}" >>"${OS_RELEASE}"
  fi
}

echo "::group:: Write image identity"

install -d "$(dirname "${IMAGE_INFO}")"
cat >"${IMAGE_INFO}" <<EOF
{
  "image-name": "$(json_escape "${IMAGE_NAME}")",
  "image-vendor": "$(json_escape "${IMAGE_VENDOR}")",
  "image-ref": "$(json_escape "${IMAGE_REF}")",
  "image-tag": "$(json_escape "${UBLUE_IMAGE_TAG}")",
  "base-image-name": "$(json_escape "${BASE_IMAGE_NAME}")",
  "fedora-version": "$(json_escape "${FEDORA_MAJOR_VERSION}")"
}
EOF

set_os_release_value "NAME" "${IMAGE_NAME}"
set_os_release_value "PRETTY_NAME" "${IMAGE_NAME} (Version: ${VERSION})"
set_os_release_value "VARIANT_ID" "${IMAGE_NAME}"
set_os_release_value "VERSION" "${VERSION} (${BASE_IMAGE_NAME})"
set_os_release_value "IMAGE_ID" "${IMAGE_NAME}"
set_os_release_value "IMAGE_VERSION" "${VERSION}"
set_os_release_value "OSTREE_VERSION" "${VERSION}"
set_os_release_value "HOME_URL" "${HOME_URL}"
set_os_release_value "DOCUMENTATION_URL" "${DOCUMENTATION_URL}"
set_os_release_value "SUPPORT_URL" "${SUPPORT_URL}"
set_os_release_value "BUG_REPORT_URL" "${BUG_REPORT_URL}"

cat "${IMAGE_INFO}"

echo "::endgroup::"
