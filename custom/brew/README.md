# Homebrew Integration

This directory contains the Brewfiles of YutoriAo. Homebrew installs command-line tools for each
user, without changes to the image.

## How It Works

| File                                   | In the image                                                 | Installed                                                                 |
| -------------------------------------- | ------------------------------------------------------------ | ------------------------------------------------------------------------- |
| [`default.Brewfile`](default.Brewfile) | `/usr/share/ublue-os/homebrew/preinstall.d/default.Brewfile` | Automatically for each user after the login, by `brew-preinstall.service` |
| [`fonts.Brewfile`](fonts.Brewfile)     | `/usr/share/ublue-os/homebrew/fonts.Brewfile`                | Only on request: `ujust install-fonts`                                    |

`brew-preinstall.service` comes from
[projectbluefin/common](https://github.com/projectbluefin/common). It runs when Homebrew is
ready. On the first boot, `brew-setup.service` installs Homebrew first, so the tools can arrive
on the second login.

The image does not ship the `system-cli.Brewfile` of common (see `build/15-common.sh`).

Personal tools come from the dotfiles of each user.

## ujust Commands

The commands are in [`custom/ujust/custom-apps.just`](../ujust/custom-apps.just):

```bash
ujust install-default-apps   # install default.Brewfile again
ujust install-fonts          # install fonts.Brewfile
ujust install-all-brew       # both
```

## Add a Brewfile

1. Create a `.Brewfile` in this directory. `10-overlay.sh` copies it to
   `/usr/share/ublue-os/homebrew/`.
2. Add a ujust command for it in [`custom/ujust/custom-apps.just`](../ujust/custom-apps.just).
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
