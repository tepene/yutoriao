#!/bin/bash
#
# Check the shell scripts and the yutoriao recipes. Change nothing.
#
#MISE description="Check shell scripts and yutoriao recipes"

set -euo pipefail

#######################################
# Run all checks, and report all failures before the exit.
# Arguments:
#   None
# Returns:
#   0 if all checks pass, 1 if one or more checks fail.
#######################################
main() {
  local status=0
  local -a scripts task_scripts recipes

  mapfile -t scripts < <(find build -type f -name '*.sh' | sort)
  mapfile -t task_scripts < <(find .mise/tasks -type f -name '*.sh' | sort)
  mapfile -t recipes < <(find custom/just -type f -name '*.just' | LC_ALL=C sort)

  echo "==> shellcheck"
  shellcheck "${scripts[@]}" "${task_scripts[@]}" || status=1

  # Only the task scripts follow the Google Shell Style Guide (.editorconfig).
  echo "==> shfmt"
  shfmt --diff "${task_scripts[@]}" || status=1

  echo "==> just --fmt"
  local recipe
  for recipe in "${recipes[@]}"; do
    just --unstable --fmt --check --justfile "${recipe}" || status=1
  done

  # build/10-overlay.sh puts all recipe files into one file. Do the same here,
  # and parse the result. This finds a recipe name that is used two times.
  echo "==> just --summary (merged recipes)"
  local merged_dir
  merged_dir="$(mktemp -d)"
  for recipe in "${recipes[@]}"; do
    cat "${recipe}"
    printf '\n'
  done >"${merged_dir}/yutoriao.just"
  just --justfile "${merged_dir}/yutoriao.just" --summary || status=1
  rm -r "${merged_dir}"

  return "${status}"
}

main "$@"
