# shellcheck shell=sh
# Start the starship prompt and zoxide in interactive bash shells, and show
# the YutoriAo logo in fastfetch.
#
# /etc/bashrc and /etc/profile read the files in /etc/profile.d in name order.
# The name of this file comes after brew.sh (Homebrew PATH) and
# bash-color-prompt.sh (the Fedora prompt), so starship sets the last prompt.
#
# starship comes from the image (Terra, see 20-desktop.sh). zoxide comes from
# Homebrew (default.Brewfile). If PATH does not have the Homebrew folder, use
# the full path. If a tool is not installed (for example before
# brew-preinstall.service is done), skip it.
# The default prompt is /usr/share/yutoriao/starship.toml (the Pure preset).
# ~/.config/starship.toml or STARSHIP_CONFIG of the user replaces it.
# fish: starship.fish from common starts starship. zoxide needs a manual line.
#
# fastfetch: /etc/xdg/fastfetch/config.jsonc shows the Fedora logo, which works
# in all terminals. In a local Ghostty window, the function fastfetch shows the
# 青 logo as an image (kitty graphics protocol, kitty-direct). Ghostty reads
# the image file itself, so this does not work over SSH. If the user has an own
# config (~/.config/fastfetch/config.jsonc), the function changes nothing.

if [ -n "${BASH_VERSION:-}" ]; then
  case $- in
    *i*)
      if command -v starship >/dev/null 2>&1; then
        # The YutoriAo default prompt, if the user has no own config. starship
        # reads ~/.config/starship.toml, also when XDG_CONFIG_HOME is set.
        if [ -z "${STARSHIP_CONFIG:-}" ] && [ ! -e "${HOME}/.config/starship.toml" ]; then
          export STARSHIP_CONFIG=/usr/share/yutoriao/starship.toml
        fi
        eval "$(starship init bash)"
      fi

      _yutoriao_zoxide="$(command -v zoxide 2>/dev/null || true)"
      if [ -z "${_yutoriao_zoxide}" ] && [ -x /home/linuxbrew/.linuxbrew/bin/zoxide ]; then
        _yutoriao_zoxide=/home/linuxbrew/.linuxbrew/bin/zoxide
      fi
      if [ -n "${_yutoriao_zoxide}" ]; then
        eval "$("${_yutoriao_zoxide}" init bash)"
      fi
      unset _yutoriao_zoxide

      fastfetch() {
        if [ "${TERM_PROGRAM:-}" = ghostty ] && [ -z "${SSH_CONNECTION:-}" ] &&
          [ ! -e "${XDG_CONFIG_HOME:-${HOME}/.config}/fastfetch/config.jsonc" ] &&
          [ -r /usr/share/yutoriao/fastfetch-logo.png ]; then
          command fastfetch --kitty-direct /usr/share/yutoriao/fastfetch-logo.png \
            --logo-width 20 --logo-height 10 "$@"
        else
          command fastfetch "$@"
        fi
      }
      ;;
  esac
fi
