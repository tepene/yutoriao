#!/bin/bash
#
# Check the shell scripts and the ujust recipes. Change nothing.
#
#MISE description="Check shell scripts and ujust recipes"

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
  mapfile -t recipes < <(find custom/ujust -type f -name '*.just' | sort)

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

  return "${status}"
}

main "$@"
