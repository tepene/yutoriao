#!/usr/bin/env bash

###############################################################################
# Cleanup
###############################################################################
# Reset the build-only dnf options, disable third-party repositories, make sure
# that no unexpected repository stays enabled, and remove build leftovers.
# Adapted from https://github.com/projectbluefin/finpilot (build/90-cleanup.sh)
#
# Not taken from finpilot, because base-main needs them:
#   - flatpak-add-fedora-repos.service stays enabled. In base-main, this
#     service adds the Flathub remote.
#   - rpm-ostreed-automatic.timer stays enabled. It gives automatic updates.
###############################################################################

set -euo pipefail
shopt -s nullglob

REPOS_DIR="/etc/yum.repos.d"

# Repositories that may stay enabled in the final image.
# fedora-multimedia: base-main enables it on purpose for codecs and Mesa.
ALLOWED_REPOS=(
  fedora
  updates
  updates-archive
  fedora-cisco-openh264
  fedora-multimedia
)

echo "::group:: Reset build-only dnf options"
dnf5 config-manager unsetopt keepcache install_weak_deps
echo "::endgroup::"

echo "::group:: Disable third-party repositories"
third_party_repo_files=(
  "${REPOS_DIR}"/_copr:*.repo
  "${REPOS_DIR}"/_copr_*.repo
  "${REPOS_DIR}"/terra*.repo
  "${REPOS_DIR}"/rpmfusion-*.repo
  "${REPOS_DIR}"/docker-ce.repo
)
for repo_file in "${third_party_repo_files[@]}"; do
  # nullglob removes only wildcard patterns without a match, not fixed names
  [[ -f "${repo_file}" ]] || continue
  echo "Disable ${repo_file}"
  sed -i -E 's@^[[:space:]]*enabled[[:space:]]*=.*@enabled=0@I' "${repo_file}"
done
echo "::endgroup::"

echo "::group:: Check enabled repositories"
# Skip the header line ("repo id  repo name"), if dnf5 prints one.
enabled_repos="$(dnf5 -q repo list --enabled | awk 'NF > 0 && !($1 == "repo" && $2 == "id") { print $1 }')"
echo "Enabled repositories:"
echo "${enabled_repos}"

unexpected_repos=()
while read -r repo_id; do
  [[ -n "${repo_id}" ]] || continue
  allowed=false
  for allowed_repo in "${ALLOWED_REPOS[@]}"; do
    if [[ "${repo_id}" == "${allowed_repo}" ]]; then
      allowed=true
      break
    fi
  done
  if [[ "${allowed}" == false ]]; then
    unexpected_repos+=("${repo_id}")
  fi
done <<<"${enabled_repos}"

if ((${#unexpected_repos[@]} > 0)); then
  echo "::error::Unexpected repositories are enabled: ${unexpected_repos[*]}" >&2
  echo "Disable them in the build script that adds them, or add them to ALLOWED_REPOS." >&2
  exit 1
fi
echo "::endgroup::"

echo "::group:: Remove build leftovers"
# bootc container lint expects /var to be empty, except for the dnf cache.
find /var -mindepth 1 -maxdepth 1 -type d ! -name cache -exec rm -rf {} +
find /var/cache -mindepth 1 -maxdepth 1 -type d ! -name libdnf5 -exec rm -rf {} +

# /run is runtime-only. dnf and the SELinux policy tools leave files there
# during the build. Keep the mount points of the build container
# (for example /run/secrets), and remove everything else.
find /run -mindepth 1 -depth -print0 |
  while IFS= read -r -d '' entry; do
    if mountpoint -q "${entry}" 2>/dev/null; then
      continue
    fi
    if [[ -d "${entry}" && ! -L "${entry}" ]]; then
      rmdir "${entry}" 2>/dev/null || true
    else
      rm -f "${entry}"
    fi
  done
echo "::endgroup::"

shopt -u nullglob
