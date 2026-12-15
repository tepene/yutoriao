#!/bin/bash
#
# Format the task scripts and the ujust recipes.
#
#MISE description="Format task scripts and ujust recipes"

set -euo pipefail

#######################################
# Write the shfmt and just formatting fixes to the files.
# Arguments:
#   None
#######################################
main() {
  local -a task_scripts recipes

  mapfile -t task_scripts < <(find .mise/tasks -type f -name '*.sh' | sort)
  mapfile -t recipes < <(find custom/ujust -type f -name '*.just' | sort)

  shfmt --write "${task_scripts[@]}"

  local recipe
  for recipe in "${recipes[@]}"; do
    just --unstable --fmt --justfile "${recipe}"
  done
}

main "$@"
