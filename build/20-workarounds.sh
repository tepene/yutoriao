#!/usr/bin/env bash

set -eoux pipefail

echo "::group:: Implement Workarounds"

# Link greetd default config
## XDG_CONFIG_DIRS not supported
rm -rf /etc/greetd
ln -sf /usr/share/yutoriao/etc/greetd /etc/greetd

# Link niri default config
## XDG_CONFIG_DIRS not supported -> https://niri-wm.github.io/niri/Integrating-niri.html#configuration
ln -sf /usr/share/yutoriao/etc/xdg/niri /etc/niri

# Copy user config files for new users
## The niri and Ghostty user configs only include the system configs. Noctalia themes
## need a user config, because they add their includes there.
cp -a /usr/share/yutoriao/etc/skel/. /etc/skel/

echo "::endgroup::"
