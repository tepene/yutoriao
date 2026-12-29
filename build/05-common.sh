#!/usr/bin/env bash

###############################################################################
# Common
###############################################################################
# Copy some shared files of Project Bluefin into the image:
# https://github.com/projectbluefin/common (system_files/shared)
#
# Common is made for Bluefin (Dakota and Utah). Thus this script copies only
# the files in common-allowlist.txt: the Flatpak and Homebrew preinstall
# services, the setup services, the TPM2 unlock script, the container signature
# policy, some uupd units and some udev rules.
#
# Each file in common must be in common-allowlist.txt or in common-ignore.txt.
# If common adds a file that is in neither list, the build stops. Thus an
# update of common cannot add a file without a review. If a file of the
# allowlist is missing in common, the build also stops.
#
# This script runs before 10-overlay.sh. Thus the YutoriAo files replace the
# common files that have the same path.
###############################################################################

set -euo pipefail

COMMON="/ctx/oci/common"
ALLOWLIST="/ctx/build/common-allowlist.txt"
IGNORELIST="/ctx/build/common-ignore.txt"

# Print the entries of a list file without comments and empty lines.
read_list() {
  grep -Ev '^[[:space:]]*(#|$)' "$1"
}

mapfile -t allowed < <(read_list "${ALLOWLIST}")
mapfile -t ignored < <(read_list "${IGNORELIST}")

is_allowed() {
  local entry
  for entry in "${allowed[@]}"; do
    [[ "$1" == "${entry}" ]] && return 0
  done
  return 1
}

is_ignored() {
  local pattern
  for pattern in "${ignored[@]}"; do
    # shellcheck disable=SC2053 # The pattern is a glob on purpose.
    [[ "$1" == ${pattern} ]] && return 0
  done
  return 1
}

echo "::group:: Compare common with the allowlist and the ignore list"
errors=0

for path in "${allowed[@]}"; do
  if [[ ! -e "${COMMON}${path}" && ! -L "${COMMON}${path}" ]]; then
    echo "::error::${path} is in common-allowlist.txt, but not in common." >&2
    errors=$((errors + 1))
  fi
  if is_ignored "${path}"; then
    echo "::error::${path} is in common-allowlist.txt and in common-ignore.txt." >&2
    errors=$((errors + 1))
  fi
done

while IFS= read -r -d '' file; do
  path="${file#"${COMMON}"}"
  if ! is_allowed "${path}" && ! is_ignored "${path}"; then
    echo "::error::${path} is new in common. Add it to common-allowlist.txt or common-ignore.txt." >&2
    errors=$((errors + 1))
  fi
done < <(find "${COMMON}" \( -type f -o -type l \) -print0)

if ((errors > 0)); then
  echo "::error::${errors} problem(s) with the common file lists." >&2
  exit 1
fi
echo "::endgroup::"

echo "::group:: Copy the allowed common files"
cd "${COMMON}"
for path in "${allowed[@]}"; do
  cp -av --parents -- ".${path}" /
done
echo "::endgroup::"

echo "::group:: Remove Flatpark from the Flatpak preset"
# The preset also enables flatpark-filter-copy.path. YutoriAo does not ship it.
sed -i '/flatpark-filter-copy/d' \
  /usr/lib/systemd/system-preset/02-flatpak-appstream-refresh.preset
echo "::endgroup::"

echo "::group:: Enable the common services"
systemctl enable flatpak-preinstall.service
systemctl enable flatpak-appstream-refresh.timer
systemctl enable ublue-system-setup.service
systemctl --global enable ublue-user-setup.service
systemctl --global enable brew-preinstall.service
echo "::endgroup::"
