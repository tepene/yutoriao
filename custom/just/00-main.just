# vim: set ft=make :
################
### 00-main.just
################
## The start of /usr/share/yutoriao/just/yutoriao.just. build/10-overlay.sh
## puts all .just files of this folder into that one file, in name order, so
## this file comes first. Each recipe name can be used only one time.

# Show the available commands (the first recipe is the default)
_default:
    #!/usr/bin/bash
    just --justfile "{{ justfile() }}" --list --list-heading $'Available commands:\n' --list-prefix $' - '
