# Kitty Fastfetch Theme

A Kitty-focused Fastfetch dashboard with a cropped transparent logo and a compact system panel.

![Preview](assets/screenshot.png)

## Requirements

- Arch Linux or an Arch-based system
- `fastfetch`
- `kitty`
- `zsh`
- A Nerd Font, for example JetBrainsMono Nerd Font
- Common system tools: `awk`, `sed`, `df`, `lspci`, `pacman`

Install the main Arch packages:

```sh
sudo pacman -S --needed fastfetch kitty zsh pciutils
```

Optional Nerd Font:

```sh
sudo pacman -S --needed ttf-jetbrains-mono-nerd
```

Upstream guides:

- Fastfetch: <https://github.com/fastfetch-cli/fastfetch>
- Kitty: <https://sw.kovidgoyal.net/kitty/binary/>

## Recommended Kitty Theme

This dashboard was designed around Catppuccin Kitty Mocha.

The Fastfetch config does not install or load the Kitty theme by itself. It only prints ANSI colors such as cyan, magenta, yellow, and bright black. Kitty decides how those colors look based on the active terminal theme.

Install Catppuccin for Kitty separately:

<https://github.com/catppuccin/kitty>

Then include the Mocha theme in your Kitty config:

```conf
include themes/mocha.conf
```

## Optional Kitty Config

The repository includes the Kitty settings used for the preview:

```text
kitty/kitty.conf.example
```

It is not installed automatically because overwriting `~/.config/kitty/kitty.conf` would be too intrusive. Use it as a reference or copy the parts you want.

The important settings are:

- `include themes/mocha.conf` for Catppuccin Mocha colors
- `font_family JetBrainsMono Nerd Font` for icons
- `background_opacity 0.9` for the transparent look
- `window_padding_width 10` for spacing

## Install

```sh
git clone https://github.com/Kadeuh/kitty-fastfetch-theme.git
cd kitty-fastfetch-theme
./install.sh
fastfetch
```

The installer logs every important step:

- repository checks
- dependency checks
- staging directory creation
- config generation
- script syntax validation
- backup creation
- file installation
- final Fastfetch validation

The installer does not install system packages automatically. If a dependency is missing, it prints the recommended Arch command and exits.

If a step fails after installation starts, the installer rolls back automatically.

If you already maintain a custom `~/.config/fastfetch` setup, manual install is still the safest option. The installer creates a backup and can roll back on failure, but it intentionally replaces `config.jsonc`, `dashboard.zsh`, and `assets/logo.png`.

## What Gets Installed

```text
~/.config/fastfetch/config.jsonc
~/.config/fastfetch/dashboard.zsh
~/.config/fastfetch/assets/logo.png
```

If an existing Fastfetch config is found, it is backed up to:

```text
~/.config/fastfetch.backup.YYYYMMDD-HHMMSS
```

## Change The Logo

Replace this file before running `./install.sh`:

```text
assets/logo.png
```

Use a transparent PNG for the best result. The current config expects a logo that works well around these Fastfetch dimensions:

```jsonc
"width": 35,
"height": 15
```

You can tune those values in:

```text
fastfetch/config.template.jsonc
```

Then run:

```sh
./install.sh
```

## Auto-run In Kitty

Add this to your `.zshrc` if you want Fastfetch to show once when opening Kitty:

```zsh
if [[ -o interactive ]] && [[ -z "$FASTFETCH_SHOWN" ]] && [[ "$TERM" == "xterm-kitty" ]]; then
  export FASTFETCH_SHOWN=1
  fastfetch
fi
```

## SSH Note

Kitty sets:

```text
TERM=xterm-kitty
```

Some remote hosts do not ship the `xterm-kitty` terminfo. If commands like `clear`, `vim`, or `htop` fail over SSH with `unknown terminal type xterm-kitty`, force a common terminal type for SSH:

```zsh
ssh() {
  TERM=xterm-256color command ssh "$@"
}
```

## Screenshot

Before publishing your fork, take a screenshot of the terminal and save it as:

```text
assets/screenshot.png
```

That path is already referenced by the README preview.
