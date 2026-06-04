#!/usr/bin/env sh
set -eu

program=$(basename "$0")
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
install_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir="${install_dir}.backup.${timestamp}"
staging_dir=""
rollback_enabled=0
had_existing_install=0

log() {
  printf '[%s] %s\n' "$program" "$*"
}

die() {
  log "ERROR: $*"
  exit 1
}

print_dependency_help() {
  log "Required dependencies are missing"
  log "This installer will not install system packages automatically."
  log "Install the missing packages manually, then run ./install.sh again."
  log "Arch Linux:"
  log "  sudo pacman -S --needed fastfetch kitty zsh pciutils"
  log "Optional Nerd Font example:"
  log "  sudo pacman -S --needed ttf-jetbrains-mono-nerd"
  log "Upstream installation guides:"
  log "  fastfetch: https://github.com/fastfetch-cli/fastfetch"
  log "  kitty: https://sw.kovidgoyal.net/kitty/binary/"
}

cleanup() {
  if [ -n "$staging_dir" ] && [ -d "$staging_dir" ]; then
    rm -rf "$staging_dir"
  fi
}

rollback() {
  log "Rollback requested"

  if [ "$had_existing_install" -eq 1 ] && [ -d "$backup_dir" ]; then
    log "Restoring previous config from: $backup_dir"
    rm -rf "$install_dir"
    cp -a "$backup_dir" "$install_dir"
    log "Rollback complete"
  else
    log "No previous config was detected; removing partial install"
    rm -rf "$install_dir"
    log "Rollback complete"
  fi
}

on_exit() {
  status=$?

  if [ "$status" -ne 0 ] && [ "$rollback_enabled" -eq 1 ]; then
    rollback
  fi

  cleanup
  exit "$status"
}

trap on_exit EXIT

usage() {
  cat <<'EOF'
Usage: ./install.sh

Installs the Fastfetch Kitty dashboard into:
  ${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch

The installer checks dependencies, backs up an existing Fastfetch config, and
rolls back automatically if an install step fails.

It does not install system packages automatically. If dependencies are missing,
it prints the Arch Linux package command and exits.
EOF
}

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
  "")
    ;;
  *)
    die "Unknown argument: $1"
    ;;
esac

log "Repository: $repo_dir"
log "Install directory: $install_dir"
log "Backup directory: $backup_dir"

for file in \
  "$repo_dir/fastfetch/dashboard.zsh" \
  "$repo_dir/fastfetch/config.template.jsonc" \
  "$repo_dir/assets/logo.png"
do
  log "Checking repository file: $file"
  [ -f "$file" ] || die "Missing required file: $file"
done

missing_commands=""
for command_name in fastfetch kitty zsh awk sed df lspci pacman date mktemp cp chmod mkdir rm grep
do
  log "Checking command: $command_name"
  if ! command -v "$command_name" >/dev/null 2>&1; then
    missing_commands="${missing_commands}${missing_commands:+ }$command_name"
  fi
done

if [ -n "$missing_commands" ]; then
  log "Missing commands: $missing_commands"
  print_dependency_help
  exit 1
fi

log "Creating staging directory"
staging_dir=$(mktemp -d "${TMPDIR:-/tmp}/kitty-fastfetch-theme.XXXXXX")
log "Staging directory: $staging_dir"

log "Copying dashboard script into staging"
cp "$repo_dir/fastfetch/dashboard.zsh" "$staging_dir/dashboard.zsh"
chmod +x "$staging_dir/dashboard.zsh"

log "Copying logo into staging"
mkdir -p "$staging_dir/assets"
cp "$repo_dir/assets/logo.png" "$staging_dir/assets/logo.png"

log "Generating Fastfetch config from template"
escaped_install_dir=$(printf '%s' "$install_dir" | sed 's/[#&]/\\&/g')
sed "s#__INSTALL_DIR__#$escaped_install_dir#g" \
  "$repo_dir/fastfetch/config.template.jsonc" > "$staging_dir/config.jsonc"

log "Validating generated config"
if grep -q '__INSTALL_DIR__' "$staging_dir/config.jsonc"; then
  die "Generated config still contains template placeholders"
fi

log "Validating dashboard script syntax"
zsh -n "$staging_dir/dashboard.zsh"

if [ -d "$install_dir" ]; then
  had_existing_install=1
  log "Existing Fastfetch config detected"
  log "Creating backup: $backup_dir"
  cp -a "$install_dir" "$backup_dir"
else
  log "No existing Fastfetch config detected"
fi

rollback_enabled=1

log "Creating install directories"
mkdir -p "$install_dir/assets"

log "Installing dashboard script"
cp "$staging_dir/dashboard.zsh" "$install_dir/dashboard.zsh"
chmod +x "$install_dir/dashboard.zsh"

log "Installing logo"
cp "$staging_dir/assets/logo.png" "$install_dir/assets/logo.png"

log "Installing Fastfetch config"
cp "$staging_dir/config.jsonc" "$install_dir/config.jsonc"

log "Running final Fastfetch validation"
if ! validation_output=$(fastfetch --config "$install_dir/config.jsonc" --show-errors true 2>&1); then
  log "Fastfetch validation output:"
  printf '%s\n' "$validation_output"
  die "Fastfetch validation failed"
fi

rollback_enabled=0

log "Install complete"
if [ "$had_existing_install" -eq 1 ]; then
  log "Backup kept at: $backup_dir"
  log "If you want to undo manually, restore that directory to: $install_dir"
fi
log "Run: fastfetch"
