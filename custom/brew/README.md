# Homebrew Integration

This directory contains the Brewfiles of YutoriAo. Homebrew installs command-line tools for each
user, without changes to the image.

## How It Works

| File                                   | In the image                                                 | Installed                                                                 |
| -------------------------------------- | ------------------------------------------------------------ | ------------------------------------------------------------------------- |
| [`default.Brewfile`](default.Brewfile) | `/usr/share/ublue-os/homebrew/preinstall.d/default.Brewfile` | Automatically for each user after the login, by `brew-preinstall.service` |
| [`fonts.Brewfile`](fonts.Brewfile)     | `/usr/share/yutoriao/brew/fonts.Brewfile`                    | Only on request: `yutoriao install-fonts`                                 |

`default.Brewfile` must be in `preinstall.d`, because `brew-preinstall` reads only this folder.
The opt-in Brewfiles are only for the yutoriao recipes, so they are in `/usr/share/yutoriao/brew/`.

`brew-preinstall.service` comes from
[projectbluefin/common](https://github.com/projectbluefin/common). It runs when Homebrew is
ready. On the first boot, `brew-setup.service` installs Homebrew first, so the tools can arrive
on the second login.

The image does not ship the `system-cli.Brewfile` of common (see `build/05-common.sh`).

Personal tools come from the dotfiles of each user.

## yutoriao Commands

The commands are in [`custom/just/custom-apps.just`](../just/custom-apps.just):

```bash
yutoriao install-default-apps   # install default.Brewfile again
yutoriao install-fonts          # install fonts.Brewfile
yutoriao install-all-brew       # both
```

## Add a Brewfile

1. Create a `.Brewfile` in this directory. `10-overlay.sh` copies it to
   `/usr/share/yutoriao/brew/`.
2. Add a yutoriao command for it in [`custom/just/custom-apps.just`](../just/custom-apps.just).
3. The workflow `validate-brewfiles.yml` checks each Brewfile in a pull request.

## File Format

```ruby
# Add a tap (third-party repository)
tap "user/repo"

# Install a formula (CLI tool)
brew "ripgrep"

# Install a cask. On Linux, casks work for fonts and some apps.
cask "font-jetbrains-mono-nerd-font"
```

## Resources

- [Homebrew Documentation](https://docs.brew.sh/)
- [Brewfile Documentation](https://docs.brew.sh/Brew-Bundle-and-Brewfile)
