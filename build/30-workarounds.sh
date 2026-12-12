#!/usr/bin/env bash

###############################################################################
# Workarounds
###############################################################################
# greetd and niri do not read XDG_CONFIG_DIRS. Link their system config
# locations in /etc to the read-only YutoriAo defaults in /usr.
###############################################################################

set -euo pipefail

echo "::group:: Link default configs"

# greetd reads only /etc/greetd
rm -rf /etc/greetd
ln -sf /usr/share/yutoriao/etc/greetd /etc/greetd

# niri reads only /etc/niri as system config
# https://niri-wm.github.io/niri/Integrating-niri.html#configuration
ln -sf /usr/share/yutoriao/etc/xdg/niri /etc/niri

echo "::endgroup::"
